# Tells PostHog (US cloud) that a user opened a page, to see which pages each one visits most (decision 118). Only
# numbers go: which user, which kind of page and the ids of its company and card, never a name, a title, a URL or
# anything written on a card. The user's name goes along so PostHog lists people by it. PostHog would place each visit
# on a map from the IP it comes from (the server's), so that's turned off too. Only in production and with
# posthog.project_token in the credentials (a write-only token, safe to share); elsewhere nothing is sent.
class Posthog
  ENDPOINT = URI("https://us.i.posthog.com/i/v0/e/")
  OPEN_TIMEOUT, READ_TIMEOUT = 3, 5

  def page_viewed(user, page, organization_id: nil, topic_id: nil, at: Time.current)
    return unless configured?

    response = deliver(api_key: token, event: "page_viewed", distinct_id: user.id.to_s, timestamp: at.iso8601,
      properties: { page: page, organization_id: organization_id, topic_id: topic_id, "$set": { name: user.name }, "$geoip_disable": true }.compact)
    raise "PostHog answered #{response.code}: #{response.body}" unless response.is_a?(Net::HTTPSuccess)
  end

  def configured?
    Rails.env.production? && token.present?
  end

  private
    def deliver(payload)
      Net::HTTP.start(ENDPOINT.host, ENDPOINT.port, use_ssl: true, open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT,
        write_timeout: READ_TIMEOUT) { |http| http.post(ENDPOINT.path, payload.to_json, "Content-Type" => "application/json") }
    end

    def token
      Rails.application.credentials.dig(:posthog, :project_token)
    end
end
