# Files an issue in Linear's Triage for orgnotes (config.x.feedback_linear), as the App Feedback OAuth app in the
# name of a user, so Linear shows "Ana (via App Feedback)". It asks Linear for the app's token each time
# (linear.client_id and client_secret in the credentials); without them nothing is filed. Used by a thumb down
# (Assistant::Feedback::Issue) and by what a user sends from the footer (Feedback::Issue).
class Linear
  TYPES = %w[ Bug Feature Polish ].freeze
  CREATE = <<~GRAPHQL.squish
    mutation($input: IssueCreateInput!) { issueCreate(input: $input) { success issue { url } } }
  GRAPHQL

  # Files it, labelled with its type (and the area's label when given), and returns its URL; nil without the app's
  # credentials. Without a user it's the app's own issue (Backup::Failure).
  def file(title:, description:, user:, type:, area_label_id: nil)
    return unless configured?

    response = deliver(title: title, description: description, createAsUser: user&.name, labelIds: [ config[:label_ids][type], area_label_id ].compact,
      **config.slice(:team_id, :project_id, :state_id).transform_keys { |key| key.to_s.camelize(:lower).to_sym })
    url = (JSON.parse(response.body).dig("data", "issueCreate", "issue", "url") if response.is_a?(Net::HTTPSuccess))
    raise "Linear answered #{response.code}: #{response.body}" unless url

    url
  end

  # Whether the app's credentials are there, to skip drafting an issue that won't be filed.
  def configured?
    credentials.present?
  end

  private
    # Linear's GraphQL API, which answers 200 with "errors" when the issue isn't created.
    def deliver(input)
      Net::HTTP.post(URI("https://api.linear.app/graphql"), { query: CREATE, variables: { input: input.compact } }.to_json,
        "Authorization" => "Bearer #{access_token}", "Content-Type" => "application/json")
    end

    # A token for the app itself (client credentials), so the issue is the app's and not a person's.
    def access_token
      response = Net::HTTP.post_form(URI("https://api.linear.app/oauth/token"),
        grant_type: "client_credentials", scope: "read,write", **credentials.slice(:client_id, :client_secret))
      raise "Linear refused the token: #{response.code} #{response.body}" unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body).fetch("access_token")
    end

    def config
      Rails.configuration.x.feedback_linear
    end

    def credentials
      Rails.application.credentials.linear&.slice(:client_id, :client_secret)&.compact_blank.then { |found| found if found&.size == 2 }
    end
end
