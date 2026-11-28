# The Linear issue for what a user sent from the footer. Claude reads it and gives it a type (Bug when something
# doesn't work, Feature when it asks for something the app can't do, Polish when it can but could do it better) and a
# title. The comment goes in as they wrote it, with the page they were on; it goes to Triage like a thumb down.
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
    linear.file(title: draft["title"], description: body, user: @feedback.user, type: draft["type"])
  end

  # What Claude makes of it; when it drafts nothing, a Bug titled with the comment.
  def draft
    response = client.messages.create(model: AiModel.id, max_tokens: 1_000, system_: PROMPT,
      tools: [ TOOL ], messages: [ { role: :user, content: story } ])
    call = response.content.map { |block| block.deep_to_h.deep_stringify_keys }.find { |block| block["type"].to_s == "tool_use" }
    call&.dig("input")&.slice("type", "title").presence || { "type" => "Bug", "title" => @feedback.comment.truncate(80) }
  end

  def story
    "What they wrote: #{@feedback.comment}\n\nThe page they were on: #{@feedback.page || "(unknown)"}"
  end

  private
    def body
      t = ->(key, **options) { I18n.t("feedbacks.issue.#{key}", **options) }
      [
        "**#{t.(:comment)}**\n\n#{@feedback.comment.gsub(/^/, "> ")}",
        ("**#{t.(:page)}** `#{@feedback.page}`" if @feedback.page),
        "---\n#{t.(:footer, id: @feedback.id, revision: @feedback.revision || "?", date: @feedback.created_at.to_date.iso8601)}"
      ].compact.join("\n\n")
    end

    def client
      Anthropic::Client.new(api_key: Rails.application.credentials.dig(:anthropic, :api_key))
    end
end
