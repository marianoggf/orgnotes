# One message in a conversation with Claude. `content` is what goes to the API, as it went or came back; `text`
# is what its bubble shows (nil for the tool results the user never sees). A notice is a bubble from the app
# itself (an error, a refusal) and never goes to Claude; so is a stop, the user interrupting a run. A message dropped from a failed run stays on screen but
# no longer goes to Claude.
class Assistant::Message < ApplicationRecord
  ROLES = %w[ user assistant notice stop ].freeze

  belongs_to :conversation, class_name: "Assistant::Conversation"
  # A file the user uploaded when Claude asked for one, and the files they attached in the field themselves. They go
  # to Claude from here, not from the content.
  has_one_attached :file
  has_many_attached :files

  # The tools that ask the user something: the run stops on them until the answer comes.
  QUESTIONS = %w[ ask request_file ].freeze
  # The most cards one answer offers to update or create (offer_card).
  OFFERS = 3

  validates :role, inclusion: { in: ROLES }

  scope :for_claude, -> { where(dropped: false, role: %w[ user assistant ]) }
  scope :shown, -> { where.not(text: nil) }

  # The files a widget's offer carried (AssistantHelper#offered_file_id), leaving out any whose id isn't one it gave.
  def self.offered_files(ids)
    Array(ids).filter_map { |id| ActiveStorage::Blob.find_signed(id, purpose: :offered_file) }
  end

  def from_user?
    role == "user"
  end

  # The question it asks the user: an ask, or a request_file call for a file.
  def question
    content.find { |block| block["type"] == "tool_use" && QUESTIONS.include?(block["name"]) } if role == "assistant"
  end

  def file_request
    question if question&.dig("name") == "request_file"
  end

  # The cards the widget offered on the way to this answer (Assistant::Tools::OfferCard), as buttons under its
  # bubble: each with its card, or none for a new card, the instruction for the card's assistant, and the files that
  # go along. One per card, OFFERS at most, and a card no longer there is left out.
  def offers
    return [] unless role == "assistant" && text

    start = conversation.messages.where(role: "user", id: ...id).where.not(text: nil).maximum(:id)
    calls = conversation.messages.where(role: "assistant", id: start.to_i..id).flat_map do |message|
      message.content.select { |block| block["type"] == "tool_use" && block["name"] == "offer_card" }
    end
    uploaded = conversation.uploaded
    offers = calls.filter_map do |call|
      instruction, topic_id, names = call["input"].values_at("instruction", "topic_id", "files")
      topic = conversation.visible_topic(topic_id) if topic_id.present?
      files = Array(names).filter_map { |name| uploaded[name.to_s.strip] }.uniq
      { topic: topic, instruction: instruction.to_s.strip, files: files } if instruction.present? && (topic || topic_id.blank?)
    end
    offers.uniq { |offer| offer[:topic] }.first(OFFERS)
  end

  # The proposal to tidy up the cards the widget offered on the way to this answer (Assistant::Tools::OfferReorganization),
  # as a button under its bubble: what the user asked for, for the assistant that makes it. Nil when it offered none.
  def reorganization_offer
    return unless role == "assistant" && text

    start = conversation.messages.where(role: "user", id: ...id).where.not(text: nil).maximum(:id)
    call = conversation.messages.where(role: "assistant", id: start.to_i..id).flat_map(&:content)
      .find { |block| block["type"] == "tool_use" && block["name"] == "offer_reorganization" }
    call && call.dig("input", "instruction").to_s.strip
  end

  # What a feedback keeps of it (Assistant::Feedback): files stay out, marked where they were.
  def to_transcript
    { "role" => role, "text" => text, "content" => content, "dropped" => dropped, "api_call" => api_call, "at" => created_at.iso8601 }
  end

  def to_api
    { role: role, content: content.map { |block| with_file(block) } }.deep_symbolize_keys
  end

  private
    # Files are kept as attachments, and put back into the content as base64 when it's sent: the file asked for
    # (`attached`), or one of the files attached, by its place among them (`attached_file`). A file Claude can't be
    # given (`told_file`) goes as its line with what it is and what it says.
    def with_file(block)
      if block["attached"]
        base64(block["type"], file)
      elsif block.key?("attached_file")
        base64(block["type"], files.attachments.sort_by(&:id).fetch(block["attached_file"]))
      elsif block.key?("told_file")
        { "type" => "text", "text" => "#{block["text"]} #{told(files.attachments.sort_by(&:id).fetch(block["told_file"]).blob, block["transcribe"])}" }
      elsif block["type"] == "tool_result" && block["content"].is_a?(Array)
        block.merge("content" => block["content"].map { |inner| with_file(inner) })
      else
        block
      end
    end

    # What Claude is told of a file it can't see or play. An audio or a video: what it says, transcribed now when it
    # wasn't (Transcript), unless the user said not to. A Word or a text file: its text. Any other: only what it is.
    def told(blob, transcribe)
      if Transcript.heard?(blob)
        kind = blob.audio? ? "an audio" : "a video"
        said = heard(blob, transcribe)
        if said.present?
          "#{kind} you can't play. What it says, transcribed, so expect slips in names and numbers (the transcript stays with the file and shows under it on the card):\n#{said}"
        else
          "#{kind} you can't play, and there's no transcript of it: you have only its name."
        end
      elsif (text = written(blob)).present?
        "a file you can't open. What it says:\n#{text}"
      else
        "a file you can't read (it isn't a picture or a PDF, or it's too big): you have only its name."
      end
    end

    # A transcription that failed isn't tried again each time this message is sent within one reply.
    def heard(blob, transcribe)
      return Transcript.read(blob) unless transcribe && !(@unheard ||= []).include?(blob.id)

      Transcript.of(blob)
    rescue Transcript::Error => error
      Rails.logger.error(error.message)
      @unheard << blob.id
      nil
    end

    def written(blob)
      Topic::Animation::Files.text_of(blob).to_s.truncate(Topic::Animation::Files::TEXT)
    rescue StandardError => error
      Rails.logger.warn("#{blob.filename} couldn't be read for Claude: #{error.class}")
      nil
    end

    def base64(type, attachment)
      { "type" => type, "source" => { "type" => "base64", "media_type" => attachment.content_type, "data" => Base64.strict_encode64(attachment.download) } }
    end
end
