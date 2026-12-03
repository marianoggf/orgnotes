# Files an issue in Linear's Triage for orgnotes (config.x.feedback_linear), as the App Feedback OAuth app in the
# name of a user, so Linear shows "Ana (via App Feedback)". It asks Linear for the app's token each time
# (linear.client_id and client_secret in the credentials); without them nothing is filed. Used by a thumb down
# (Assistant::Feedback::Issue) and by what a user sends from the footer (Feedback::Issue), which also keeps a file
# there when it's about a card's video: its voice.
class Linear
  TYPES = %w[ Bug Feature Polish ].freeze
  # Seconds to connect to Linear and to wait for each answer. What the footer sends is filed while the user waits
  # (Feedback), and kamal-proxy cuts a request at 30 seconds: without them, a slow Linear could keep it past that.
  OPEN_TIMEOUT, READ_TIMEOUT = 3, 8
  CREATE = <<~GRAPHQL.squish
    mutation($input: IssueCreateInput!) { issueCreate(input: $input) { success issue { url } } }
  GRAPHQL
  UPLOAD = <<~GRAPHQL.squish
    mutation($contentType: String!, $filename: String!, $size: Int!) {
      fileUpload(contentType: $contentType, filename: $filename, size: $size) { success uploadFile { uploadUrl assetUrl headers { key value } } }
    }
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

  # Keeps a file in Linear and returns its address there, to link from an issue's description: Linear says where to
  # put it, and it's put there. Nil without the app's credentials.
  def upload(data, filename:, content_type:)
    return unless configured?

    response = ask(UPLOAD, contentType: content_type, filename: filename, size: data.bytesize)
    file = (JSON.parse(response.body).dig("data", "fileUpload", "uploadFile") if response.is_a?(Net::HTTPSuccess))
    raise "Linear answered #{response.code}: #{response.body}" unless file

    put(file, data, content_type)
    file["assetUrl"]
  end

  # Whether the app's credentials are there, to skip drafting an issue that won't be filed.
  def configured?
    credentials.present?
  end

  private
    # Linear's GraphQL API, which answers 200 with "errors" when the issue isn't created.
    def deliver(input)
      ask(CREATE, input: input.compact)
    end

    def ask(query, **variables)
      token = access_token
      request(URI("https://api.linear.app/graphql")) do |http, path|
        http.post(path, { query: query, variables: variables }.to_json, "Authorization" => "Bearer #{token}", "Content-Type" => "application/json")
      end
    end

    def request(uri)
      Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT,
        write_timeout: READ_TIMEOUT) { |http| yield http, uri.request_uri }
    end

    # The file's bytes, sent to where Linear said, with the headers it asked for.
    def put(file, data, content_type)
      uri = URI(file.fetch("uploadUrl"))
      headers = { "Content-Type" => content_type, "Cache-Control" => "public, max-age=31536000" }
        .merge(file["headers"].to_a.to_h { |header| header.values_at("key", "value") })
      response = request(uri) { |http, path| http.put(path, data, headers) }
      raise "Linear's storage answered #{response.code}: #{response.body}" unless response.is_a?(Net::HTTPSuccess)
    end

    # A token for the app itself (client credentials), so the issue is the app's and not a person's.
    def access_token
      form = URI.encode_www_form(grant_type: "client_credentials", scope: "read,write", **credentials.slice(:client_id, :client_secret))
      response = request(URI("https://api.linear.app/oauth/token")) do |http, path|
        http.post(path, form, "Content-Type" => "application/x-www-form-urlencoded")
      end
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
