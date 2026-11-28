# The Linear issue for a thumb down. Claude reads what happened and drafts it: its type (Bug when the assistant did
# something wrong, Feature when it was asked for something it can't do, Polish when it did it but could have done
# it better), a title, what happened, and what it should have done, as the draft of a test case. It goes to Triage in
# config.x.feedback_linear, labelled with its type and the Area label AI. The App Feedback OAuth app files it
# (linear.client_id and client_secret in the credentials), asking Linear for a token each time, in the user's name,
# so Linear shows "Ana (via App Feedback)"; without the credentials nothing is filed. Only the comment, what was asked and Claude's summary go in it,
# never the conversation or the card, which stay in the app.
class Assistant::Feedback::Issue
  TYPES = %w[ Bug Feature Polish ].freeze
  TOOL = {
    name: "file_issue",
    description: "File the issue.",
    input_schema: {
      type: "object", additionalProperties: false, required: %w[ type title what_happened expected ],
      properties: {
        type: { type: "string", enum: TYPES },
        title: { type: "string", description: "Short, in Spanish, about the assistant's behaviour." },
        what_happened: { type: "string", description: "One to three sentences in Spanish: what the user asked and what the assistant did." },
        expected: { type: "string", description: "In Spanish, what the assistant should have done, written so it can be checked on a rerun " \
          "(\"hay un bloque de foto con el retrato y ningún bloque de enlace\")." }
      }
    }
  }.freeze
  PROMPT = <<~PROMPT.strip
    A user of Empresas, a small private app where a family keeps its companies' notes as cards, gave a thumb down to the app's AI assistant, which fills in a card from what the user tells it. Below are their comment and the conversation. Write the issue for the developer: always answer by calling file_issue, never in text. The type is Bug when the assistant did something wrong, Feature when they asked for something it has no way to do, Polish when it did what was asked but could have done it better. Be concrete and short, and don't copy figures or personal details from the card that the issue doesn't need.
  PROMPT

  def initialize(feedback)
    @feedback = feedback
  end

  CREATE = <<~GRAPHQL.squish
    mutation($input: IssueCreateInput!) { issueCreate(input: $input) { success issue { url } } }
  GRAPHQL

  # Files it and returns its URL, or nil without the app's credentials.
  def create
    return unless credentials

    draft = self.draft
    response = deliver(title: draft["title"], description: body(draft), createAsUser: @feedback.user.name, labelIds: [ label_id(draft["type"]), config[:area_label_id] ].compact,
      **config.slice(:team_id, :project_id, :state_id).transform_keys { |key| key.to_s.camelize(:lower).to_sym })
    url = (JSON.parse(response.body).dig("data", "issueCreate", "issue", "url") if response.is_a?(Net::HTTPSuccess))
    raise "Linear answered #{response.code}: #{response.body}" unless url

    url
  end

  # What Claude makes of it; when it drafts nothing, the comment as the title.
  def draft
    response = client.messages.create(model: AiModel.id, max_tokens: 2_000, system_: PROMPT,
      tools: [ TOOL ], messages: [ { role: :user, content: story } ])
    call = response.content.map { |block| block.deep_to_h.deep_stringify_keys }.find { |block| block["type"].to_s == "tool_use" }
    call&.dig("input")&.slice("type", "title", "what_happened", "expected").presence || fallback
  end

  # The comment and the conversation as Claude reads them: what the user said, what the assistant did and said.
  def story
    lines = @feedback.transcript.flat_map do |message|
      if message["role"] == "user" && message["text"] then [ "User: #{message["text"]}" ]
      elsif message["role"] == "notice" then [ "The app showed: #{message["text"]}" ]
      elsif message["role"] == "assistant" then message["content"].filter_map { |block| step(block) }
      else message["content"].filter_map { |block| "Tool error: #{block["content"]}" if block["is_error"] }
      end
    end
    "Their comment: #{@feedback.comment || "(none)"}\n\nThe conversation:\n#{lines.join("\n")}"
  end

  private
    def step(block)
      case block["type"]
      when "text" then "Assistant: #{block["text"]}"
      when "tool_use", "server_tool_use" then "Assistant called #{block["name"]} #{block["input"].to_json.truncate(300)}"
      end
    end

    def body(draft)
      asked = @feedback.transcript.select { |message| message["role"] == "user" && message["text"] }.map { |message| "> #{message["text"]}" }
      t = ->(key, **options) { I18n.t("assistant.feedback.issue.#{key}", **options) }
      [
        "**#{t.(:comment)}**\n\n#{@feedback.comment ? "> #{@feedback.comment}" : t.(:no_comment)}",
        ("**#{t.(:what_happened)}**\n\n#{draft["what_happened"]}" if draft["what_happened"]),
        ("**#{t.(:expected)}**\n\n#{draft["expected"]}" if draft["expected"]),
        ("**#{t.(:asked)}**\n\n#{asked.join("\n>\n")}" if asked.any?),
        "---\n#{t.(:footer, id: @feedback.id, organization: @feedback.organization.name, revision: @feedback.revision || "?", date: @feedback.created_at.to_date.iso8601)}"
      ].compact.join("\n\n")
    end

    def fallback
      { "type" => "Bug", "title" => "👎 #{@feedback.comment&.truncate(70) || I18n.t("assistant.feedback.issue.no_comment")}" }
    end

    # Linear's GraphQL API, which answers 200 with "errors" when the issue isn't created.
    def deliver(input)
      Net::HTTP.post(URI("https://api.linear.app/graphql"), { query: CREATE, variables: { input: input } }.to_json,
        "Authorization" => "Bearer #{access_token}", "Content-Type" => "application/json")
    end

    # A token for the app itself (client credentials), so the issue is the app's and not a person's.
    def access_token
      response = Net::HTTP.post_form(URI("https://api.linear.app/oauth/token"),
        grant_type: "client_credentials", scope: "read,write", **credentials.slice(:client_id, :client_secret))
      raise "Linear refused the token: #{response.code} #{response.body}" unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body).fetch("access_token")
    end

    def label_id(type)
      config[:label_ids][type]
    end

    def config
      Rails.configuration.x.feedback_linear
    end

    def credentials
      Rails.application.credentials.linear&.slice(:client_id, :client_secret)&.compact_blank.then { |found| found if found&.size == 2 }
    end

    def client
      Anthropic::Client.new(api_key: Rails.application.credentials.dig(:anthropic, :api_key))
    end
end
