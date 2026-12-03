# The Linear issue for what a user sent from the footer. Claude reads it and gives it a type (Bug when something
# doesn't work, Feature when it asks for something the app can't do, Polish when it can but could do it better) and a
# title. The comment goes in as they wrote it, with the page they were on; it goes to Triage like a thumb down.
#
# One sent from a card's video modal (decision 95) also takes a copy of the video they had in front of them: the one
# they asked for or, with none, the card's own. The video is no file: its copy is its script, what each scene shows
# and says, and its voice, kept in Linear.
class Feedback::Issue
  TOOL = {
    name: "file_issue",
    description: "File the issue.",
    input_schema: {
      type: "object", additionalProperties: false, required: %w[ type title ],
      properties: {
        type: { type: "string", enum: Linear::TYPES },
        title: { type: "string", description: "Short, in Spanish, about what they report or ask for." }
      }
    }
  }.freeze
  PROMPT = <<~PROMPT.strip
    A user of Empresas, a small private app where a family keeps its companies' notes as cards, sent an idea or a problem from the app. Below are what they wrote and the page they were on. Write the issue for the developer: always answer by calling file_issue, never in text. The type is Bug when something doesn't work, Feature when they ask for something the app has no way to do, Polish when it can do it but could do it better. Keep the title concrete and short, and don't copy figures or personal details the issue doesn't need.
  PROMPT

  def initialize(feedback)
    @feedback = feedback
  end

  # Files it and returns its URL, or nil without the app's credentials.
  def create(linear = Linear.new)
    return unless linear.configured?

    draft = self.draft
    linear.file(title: draft["title"], description: body(linear), user: @feedback.user, type: draft["type"])
  end

  # What Claude makes of it; when it drafts nothing, or doesn't answer in time, a Bug titled with the comment.
  def draft
    response = client.messages.create(model: AiModel.id, max_tokens: 1_000, system_: PROMPT,
      tools: [ TOOL ], messages: [ { role: :user, content: story } ])
    call = response.content.map { |block| block.deep_to_h.deep_stringify_keys }.find { |block| block["type"].to_s == "tool_use" }
    call&.dig("input")&.slice("type", "title").presence || untitled
  rescue Anthropic::Errors::APIError => error
    Rails.error.report(error)
    untitled
  end

  def story
    [
      "What they wrote: #{@feedback.comment}",
      "The page they were on: #{@feedback.page || "(unknown)"}",
      ("They sent it from the modal of a card's narrated video (\"Hacer un video\", a beta): it's about that video, or about how videos are made." if @feedback.topic)
    ].compact.join("\n\n")
  end

  private
    def untitled
      { "type" => "Bug", "title" => @feedback.comment.truncate(80) }
    end

    # A page that is a whole address goes bare, for Linear to link it.
    def body(linear)
      page = @feedback.page
      [
        "**#{t(:comment)}**\n\n#{@feedback.comment.gsub(/^/, "> ")}",
        ("**#{t(:page)}** #{page.start_with?("http") ? page : "`#{page}`"}" if page),
        *(video(linear) if @feedback.topic),
        "---\n#{t(:footer, id: @feedback.id, revision: @feedback.revision || "?", date: @feedback.created_at.to_date.iso8601)}"
      ].compact.join("\n\n")
    end

    # What the issue says of the video: which one it is, what was asked of it, how the last one asked for ended when
    # it failed, its voice and its script.
    def video(linear)
      topic = @feedback.topic
      asked = Topic::Animation.current(topic, @feedback.user)
      shown, card = asked&.watchable, Topic::Animation.on_card(topic)
      script, audio = shown ? [ shown.script, shown.audio.blob ] : [ card&.content&.except("audio"), card&.audio ]
      [
        "**#{t(:video)}** #{shown ? t(:video_asked, id: shown.id) : t(card ? :video_on_card : :video_none)}",
        ("**#{t(:instructions)}**\n\n#{asked.instructions.gsub(/^/, "> ")}" if asked&.instructions.present?),
        ("**#{t(:failed)}** #{asked.failure}" if asked&.failed?),
        (voice(linear, audio, topic) if audio),
        ("+++ #{t(:script)}\n\n```json\n#{JSON.pretty_generate(script)}\n```\n\n+++" if script)
      ]
    end

    # The voice's file, kept in Linear. When it can't be, the issue goes without it and says so.
    def voice(linear, audio, topic)
      url = linear.upload(audio.download, filename: "video-tarjeta-#{topic.id}.wav", content_type: audio.content_type)
      "**#{t(:voice)}** [video-tarjeta-#{topic.id}.wav](#{url})"
    rescue StandardError => error
      Rails.error.report(error)
      "**#{t(:voice)}** #{t(:voice_failed)}"
    end

    def t(key, **options)
      I18n.t("feedbacks.issue.#{key}", **options)
    end

    # Once and briefly: it's filed while the user waits, under kamal-proxy's 30 seconds, and a title isn't worth more.
    def client
      Anthropic::Client.new(api_key: Rails.application.credentials.dig(:anthropic, :api_key), timeout: 10, max_retries: 0)
    end
end
