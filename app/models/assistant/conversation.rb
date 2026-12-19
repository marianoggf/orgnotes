# A conversation with Claude, from the field under a draft's card (it fills the draft in through its tools, and the
# card is saved before and after each instruction, so what it wrote is one version to undo) or from the widget on an organization's page (it only answers, and offers a card's form for what the cards don't have). Claude is called from
# Assistant::ReplyJob, never from the browser; what it says and what it changes on the form reach the page over
# Turbo Streams.
#
# On the form it shows in the bar under the field instead of in bubbles: the step it's on while it works, and what
# went wrong if it fails; its answer isn't shown, since what it did is on the card (and one undo takes it away). A
# question (ask, or request_file for a file) shows in a bubble over the card instead, and is answered from the field.
#
# On a proposal (Topic#propose) it works the same way, but on the proposal beside the card: nothing is saved into
# the card until the user accepts it, and what it changes redraws the proposal.
#
# On a reorganization (MAR-7) it works from a field too, under the list of changes it proposes for the organization's
# cards: it writes that list with one tool, which redraws it, and changes no card.
class Assistant::Conversation < ApplicationRecord
  TURNS = 10
  IMAGE_TYPES = %w[ image/jpeg image/png image/gif image/webp ].freeze
  LIMITS = { "image" => 5.megabytes, "document" => 20.megabytes }.freeze

  belongs_to :user
  belongs_to :organization, optional: true
  belongs_to :topic, optional: true
  # On a reorganization's page (MAR-7): it proposes how to tidy up the organization's cards, and changes nothing.
  belongs_to :reorganization, class_name: "Organization::Reorganization", optional: true
  has_many :messages, -> { order(:id) }, class_name: "Assistant::Message", dependent: :destroy

  def on_form?
    topic.present?
  end

  def on_proposal?
    topic&.proposal?
  end

  def on_reorganization?
    reorganization_id.present?
  end

  # Whether it's in a field with a bar under it, the card form's or the reorganization's, and not in the widget.
  def on_field?
    on_form? || on_reorganization?
  end

  # From the frequent questions: it answers how the app works, and belongs to no organization.
  def on_faq?
    organization.nil? && topic.nil?
  end

  # Where its updates go: this user's page for the draft, the reorganization, the organization, or the frequent questions.
  def stream
    [ user, topic || reorganization || organization || :faq ]
  end

  def draft
    topic.tap { |draft| raise Assistant::Tools::Error, "The card was saved and closed: it can't be changed any more." unless draft&.draft? }
  end

  # A saved card of its organization that its user can see: one offered to update.
  def visible_topic(id)
    organization.topics.saved.visible_to(user).find_by(id: id.to_s)
  end

  # The files the user uploaded here, the one Claude asked for and the ones attached, by name: the latest when two
  # have it. The widget can offer them along with a card (Assistant::Tools::OfferCard).
  def uploaded
    messages.for_claude.where(role: "user").with_attached_file.with_attached_files
      .flat_map { |message| [ message.file.blob, *message.files.blobs ].compact }.index_by { |blob| blob.filename.to_s }
  end

  def block(id)
    draft.blocks.find_by(id: id.to_s) || raise(Assistant::Tools::Error,
      "There's no block with id \"#{id}\". The card has: #{draft.blocks.map { |block| "#{block.id} (#{block.type_key})" }.join(", ").presence || "no blocks"}.")
  end

  # What the user says, typed or spoken, with the file they upload when Claude asked for one and the files they
  # attach in the field themselves. A question still waiting gets its answer: what they wrote for an ask; the file,
  # or word that none came, for a file request. Each file attached goes along under its name, so Claude can read it
  # or put it on the card (attach_file). A picture or a PDF goes as it is; of any other file (an audio, a video, a
  # Word file, one too big to read) Claude is told what it says when that can be known, as the message is sent
  # (Assistant::Message#to_api): an audio's or a video's transcript, made then unless `transcribe` is false, and a
  # Word or text file's text. A file the widget offered with the card, or one shared from a phone (decision 134),
  # comes stored, and goes as the same file. On the form, the card as it is goes along, since the user also edits it by hand. Returns the new message, or
  # nil when there's nothing to send.
  def ask(text, file: nil, files: [], transcribe: true)
    text = text.to_s.strip
    return if text.empty? && file.nil? && files.empty?

    transaction do
      start_over_if_instructions_changed
      waiting = self.waiting
      draft.save_card if on_form? && !on_proposal? && !waiting
      content = []
      if waiting
        content += waiting.pending_results + [ answer_to(waiting.question, text, file) ]
        waiting.update!(pending_results: [])
      elsif file
        content << attached_block(file)
      end
      files.each_with_index do |upload, index|
        if readable?(upload)
          content << { type: "text", text: "Attached file \"#{filename(upload)}\":" }
          content << { type: attached_block(upload)[:type], attached_file: index }
        else
          content << { type: "text", text: "Attached file \"#{filename(upload)}\":", told_file: index, transcribe: transcribe }
        end
      end
      if !waiting || (waiting.file_request && text.present?)
        content << { type: "text", text: "#{context}#{text.presence || (files.any? ? "(files attached, no instruction)" : "(a file)")}" }
      end

      shown = text.presence || [ file, *files ].compact.map { |upload| "📎 #{filename(upload)}" }.join(" ")
      messages.create!(role: "user", content: content, text: shown, file: file, files: files)
    end
  end

  # Runs Claude on the conversation until it answers: it calls tools, gets their results and goes on, up to
  # TURNS times. It stops early when it asks for a file, or at its next step when the user stopped it. A run that
  # fails drops what it added after `instruction`, so the conversation stays valid, and says what happened.
  def reply_to(instruction)
    update!(instructions_digest: current_instructions_digest)
    TURNS.times do
      return stopped(instruction) if stopped_since?(instruction)

      started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      response = client.beta.messages.create(**request)
      return stopped(instruction) if stopped_since?(instruction)

      answer = messages.create!(role: "assistant", content: response.content.map(&:deep_to_h), api_call: {
        id: response.id, model: response.model, stop_reason: response.stop_reason, usage: response.usage.to_h,
        seconds: (Process.clock_gettime(Process::CLOCK_MONOTONIC) - started).round(2)
      })

      case response.stop_reason
      when :pause_turn
        next
      when :refusal
        return fail_since(instruction, :refused)
      when :tool_use
        calls = answer.content.select { |block| block["type"] == "tool_use" }
        results = []
        calls.reject { |call| Assistant::Message::QUESTIONS.include?(call["name"]) }.each do |call|
          return stopped(instruction) if stopped_since?(instruction)

          results << run(call)
        end
        if (question = answer.question)
          answer.update!(pending_results: results, text: question_text(question))
          return show(answer)
        end
        messages.create!(role: "user", content: results)
      else
        return fail_since(instruction, :cut) if answer.content.any? { |block| block["type"] == "tool_use" }

        answer.update!(text: answer.content.filter_map { |block| block["text"] if block["type"] == "text" }.join.strip.presence || I18n.t("assistant.done"))
        return show(answer)
      end
    end
    fail_since(instruction, :halfway)
  rescue Anthropic::Errors::AuthenticationError
    fail_since(instruction, :bad_key)
  rescue Anthropic::Errors::RateLimitError
    fail_since(instruction, :busy)
  rescue Anthropic::Errors::APIConnectionError
    fail_since(instruction, :unreachable)
  rescue Anthropic::Errors::APIError => error
    Rails.logger.error("Claude: #{error.message}")
    fail_since(instruction, :failed)
  end

  # The × at the end of the field, or Esc, while it works: the run ends at its next step and what it added no longer
  # goes to Claude, nor does the instruction, unless it answered a question. What it already wrote on the card stays
  # there, saved as one version, so one undo takes it away.
  def stop
    return unless state == :working

    instruction = messages.where(role: "user").where.not(text: nil).last
    transaction do
      drop_since(instruction)
      instruction.update!(dropped: true) if instruction.content.none? { |block| block["type"] == "tool_result" }
      messages.create!(role: "stop", text: I18n.t("assistant.stopped"))
    end
    save_card if on_field?
  end

  # Where the field stands, from its last message not dropped, for a page that missed what came over its stream or was opened
  # meanwhile: :working while a reply is on its way (Claude's steps on the way have no text yet), :asking while a question waits, :failed, :stopped, or :done.
  def state
    last = messages.where(dropped: false).last
    if last.nil? then nil
    elsif last.role == "notice" then :failed
    elsif last.role == "stop" then :stopped
    elsif last.from_user? || (last.role == "assistant" && last.text.nil?) then :working
    elsif last == waiting then :asking
    else :done
    end
  end

  # Whether the assistant changed the card since the instruction it's on: answers to its questions are part of it.
  def changed_card?
    start = messages.for_claude.where(role: "user").reverse.find { |message| message.content.none? { |block| block["type"] == "tool_result" } }
    messages.for_claude.where(role: "assistant").where(id: start&.id.to_i..).any? do |message|
      message.content.any? { |block| block["type"] == "tool_use" && Assistant::Tools::CHANGING.include?(block["name"]) }
    end
  end

  # Claude's last message, when it's a question still waiting for its answer.
  def waiting
    last = messages.for_claude.last
    last if last&.question
  end

  # The card as the user has it now, in each message they send from the form.
  def card
    { title: draft.title, kind: draft.kind.name, blocks: draft.blocks.map { |block| { block_id: block.id.to_s, **block.to_assistant } } }
  end

  # What a tool changed, shown as it happens on every form open on the card, not only the user's (decision 129). On a
  # proposal, the proposal is drawn again.
  def show_title
    return show_proposal if on_proposal?

    draft.show_editors(:replace, target: "topic_title", partial: "topics/title", locals: { topic: draft })
  end

  def show_kind
    return show_proposal if on_proposal?

    draft.show_editors(:replace, target: "topic_kind", partial: "topics/kind", locals: { topic: draft })
  end

  def show_block(block, before: nil, added: false)
    return show_proposal if on_proposal?

    locals = { block: block, changed: true }
    if before
      draft.show_editors(:before, target: ActionView::RecordIdentifier.dom_id(before), partial: "blocks/editor", locals: locals)
    elsif added
      draft.show_editors(:append, target: "blocks", partial: "blocks/editor", locals: locals)
    else
      draft.redraw_editors_block(block, changed: true)
    end
  end

  def hide_block(block)
    return show_proposal if on_proposal?

    draft.remove_editors_block(block)
  end

  # What Claude is given besides the messages, as it is now: the model, the system prompt and the tools.
  def instructions
    { model: AiModel.id, system: system_prompt, tools: tool_definitions }
  end

  private
    def context
      if on_form?
        "<card>\n#{card.to_json}\n</card>\n\n"
      elsif on_reorganization?
        "<proposal>\n#{{ summary: reorganization.summary, changes: reorganization.proposed }.to_json}\n</proposal>\n\n"
      end
    end

    def client
      Anthropic::Client.new(api_key: Rails.application.credentials.dig(:anthropic, :api_key))
    end

    # Low effort everywhere but on a reorganization, which compares every card of the organization at once (MAR-7).
    def request
      {
        model: AiModel.id, max_tokens: 16_000, output_config: { effort: on_reorganization? ? :medium : :low },
        system_: [ { type: "text", text: system_prompt, cache_control: { type: "ephemeral" } } ],
        cache_control: { type: "ephemeral" },
        tools: tool_definitions.presence,
        messages: claude_messages
      }.compact.merge(AiModel.fallbacks)
    end

    # On a reorganization, the cards' files go first in the first message, the same on every request, so they're read
    # from the cache after the first one.
    def claude_messages
      sent = messages.for_claude.map(&:to_api)
      if on_reorganization? && sent.any? && reorganization.files.any?
        sent.first[:content] = reorganization.files + sent.first[:content]
      end
      sent
    end

    def system_prompt
      Assistant::Prompt.new(self).to_s
    end

    # On the frequent questions it has nothing to read but the questions themselves, which are in its prompt. A
    # reorganization works from the cards alone, so it doesn't search the web.
    def tool_definitions
      return [] if on_faq?

      Assistant::Tools.for(self).map(&:definition) + (on_reorganization? ? [] : [ Assistant::Tools::WEB_SEARCH ])
    end

    # Claude's instructions (the system prompt and the tools) as they are now, as a digest. Each run keeps the one it
    # ran with (`instructions_digest`).
    def current_instructions_digest
      Digest::SHA256.hexdigest([ system_prompt, tool_definitions ].to_json)
    end

    # Claude's earlier thinking is bound to the instructions it was made with, and the API refuses it once they
    # change: the prompt or a tool changed in the code, the day changed, or another card did. Then the conversation
    # starts over: what was said before stays, but no longer goes to Claude. On the form the card goes with each
    # message, so it still knows what's in it.
    def start_over_if_instructions_changed
      return if instructions_digest == current_instructions_digest || messages.for_claude.none?

      messages.for_claude.update_all(dropped: true)
    end

    def run(call)
      show_step(call) if on_field?
      tool = Assistant::Tools.for(self).find { |candidate| candidate.definition[:name] == call["name"] }
      raise Assistant::Tools::Error, "There's no tool called \"#{call["name"]}\"." unless tool

      { type: "tool_result", tool_use_id: call["id"], content: tool.call(call["input"]) }
    rescue Assistant::Tools::Error => error
      { type: "tool_result", tool_use_id: call["id"], content: error.message, is_error: true }
    end

    def question_text(question)
      if question["name"] == "ask"
        question.dig("input", "question").to_s.strip.presence || I18n.t("assistant.what_now")
      else
        question.dig("input", "ask").to_s.strip.presence || I18n.t("assistant.upload_#{question.dig("input", "kind")}")
      end
    end

    # The answer to a question: what the user wrote, with the card as it is now, or the file they were asked for.
    def answer_to(question, text, file)
      return file_result(question, file) if question["name"] == "request_file"

      { type: "tool_result", tool_use_id: question["id"], content: "#{context}#{text.presence || "(no answer)"}" }
    end

    def file_result(request, file)
      return { type: "tool_result", tool_use_id: request["id"], content: "The user didn't upload a file." } unless file

      block = attached_block(file)
      if block[:type] == "unsupported"
        { type: "tool_result", tool_use_id: request["id"], content: "\"#{file.original_filename}\" isn't a picture or a PDF.", is_error: true }
      elsif file.size > LIMITS.fetch(block[:type])
        { type: "tool_result", tool_use_id: request["id"], content: "\"#{file.original_filename}\" is too big to read.", is_error: true }
      else
        { type: "tool_result", tool_use_id: request["id"], content: [ { type: "text", text: "The user uploaded \"#{file.original_filename}\"." }, block ] }
      end
    end

    # A picture or a PDF Claude can read: not too big for it.
    def readable?(upload)
      type = attached_block(upload)[:type]
      type != "unsupported" && (upload.try(:byte_size) || upload.size) <= LIMITS.fetch(type)
    end

    # An upload's name, or a stored file's.
    def filename(upload)
      upload.try(:original_filename) || upload.filename.to_s
    end

    # The file goes to Claude from the message's attachment (Assistant::Message#to_api).
    def attached_block(file)
      type = if IMAGE_TYPES.include?(file.content_type) then "image"
      elsif file.content_type == "application/pdf" then "document"
      else "unsupported"
      end
      { type: type, attached: true }
    end

    def fail_since(instruction, reason)
      drop_since(instruction)
      show(messages.create!(role: "notice", text: I18n.t("assistant.#{reason}")))
    end

    def drop_since(instruction)
      messages.where(id: instruction.id.succ.., role: %w[ user assistant ]).update_all(dropped: true)
    end

    def stopped_since?(instruction)
      messages.where(id: instruction.id.succ.., role: "stop").exists?
    end

    # The run found it was stopped: what it added since goes, and the field is told again how it ended, since what
    # the run sent after the stop (a step in the bar, a change on the card) came after the stop's own answer.
    def stopped(instruction)
      drop_since(instruction)
      show(messages.where(role: "stop").last)
    end

    def show(message)
      return broadcast(:append, target: "assistant_thread", partial: "assistant/messages/message", locals: { message: message }) unless on_field?

      if message.question
        show_bar(nil, nil)
        show_bubble(message)
      elsif message.role == "notice"
        show_bar(:failed, message.text)
      elsif message.role == "stop"
        show_bar(nil, nil)
        show_bubble(message)
      else
        show_bar(:done, nil)
        show_bubble(message) unless changed_card?
      end
      save_card
    end

    # A question goes in the bubble over the card, and the field waits for its answer. So does an answer when the
    # card didn't change (it couldn't do what was asked, say): when it did, what it did is on the card.
    def show_bubble(message)
      broadcast(:replace, target: "instruction_question", partial: "assistant/messages/question",
        locals: { text: message.text, file_request: message.file_request, asking: message.question.present? })
    end

    # What the bar says while it works: the tool it's running.
    def show_proposal
      broadcast(:replace, target: "proposal_card", partial: "topics/proposals/card", locals: { proposal: draft.reload })
    end

    def show_step(call)
      key = call["name"] == "add_block" ? "add_block.#{call.dig("input", "type")}" : call["name"]
      show_bar(:working, I18n.t("assistant.steps.#{key}", default: I18n.t("assistant.steps.working")))
    end

    def show_bar(state, text)
      broadcast(:replace, target: "instruction_bar", partial: "assistant/messages/bar",
        locals: { state: state, text: text })
    end

    # What the instruction changed goes into the card as one version, in the user's name, unless the form was closed meanwhile. The
    # history is redrawn on every form open on the card, and Publicar and the three dots on the user's, since a new
    # card's first save makes its card. A proposal isn't saved:
    # it's drawn again, unless it was accepted or discarded meanwhile. So is a reorganization's list of changes.
    def save_card
      return show_reorganization if on_reorganization?

      draft = Topic.where(draft: true).find_by(id: topic_id) or return
      return show_proposal if draft.proposal?

      Current.set(user: user) do
        draft.save_card
        draft.show_editors(:replace, target: "card_history", partial: "topics/history", locals: { topic: draft })
        broadcast(:replace, target: "card_publication", partial: "topics/publication", locals: { topic: draft })
        broadcast(:replace, target: "card_menu", partial: "topics/menu", locals: { topic: draft }, attributes: { method: :morph })
      end
    end

    def show_reorganization
      reorganization = Organization::Reorganization.pending.find_by(id: reorganization_id) or return
      broadcast(:replace, target: "reorganization_changes", partial: "organizations/reorganizations/changes", locals: { reorganization: reorganization })
    end

    def broadcast(action, **options)
      Turbo::StreamsChannel.public_send("broadcast_#{action}_to", stream, **options)
    end
end
