require "test_helper"

class PosthogTest < ActiveSupport::TestCase
  setup do
    @posthog = Posthog.new
    @posthog.define_singleton_method(:configured?) { true }
    @posthog.define_singleton_method(:token) { "phc_test" }
  end

  test "a visit sends only numbers: the user, the kind of page, its company and card, and the user's name" do
    sent = nil
    @posthog.define_singleton_method(:deliver) { |payload| sent = payload; Net::HTTPOK.new("1.1", "200", "OK") }
    at = Time.zone.local(2026, 12, 5, 10)

    @posthog.page_viewed(users(:mariano), "topic", organization_id: 7, topic_id: 42, at: at)

    assert_equal({ api_key: "phc_test", event: "page_viewed", distinct_id: users(:mariano).id.to_s, timestamp: at.iso8601,
      properties: { page: "topic", organization_id: 7, topic_id: 42, "$set": { name: users(:mariano).name }, "$geoip_disable": true } }, sent)
  end

  test "a page without a company or a card sends neither" do
    sent = nil
    @posthog.define_singleton_method(:deliver) { |payload| sent = payload; Net::HTTPOK.new("1.1", "200", "OK") }

    @posthog.page_viewed(users(:mariano), "faq")

    assert_equal %i[ page $set $geoip_disable ], sent[:properties].keys
  end

  test "a PostHog error fails the job, so it shows" do
    unauthorized = Net::HTTPUnauthorized.new("1.1", "401", "Unauthorized").tap do |response|
      response.instance_variable_set(:@body, { error: "invalid api key" }.to_json)
      response.instance_variable_set(:@read, true)
    end
    @posthog.define_singleton_method(:deliver) { |_payload| unauthorized }

    error = assert_raises(RuntimeError) { @posthog.page_viewed(users(:mariano), "faq") }
    assert_match "PostHog answered 401", error.message
  end

  test "outside production nothing is sent, even with the token around" do
    posthog = Posthog.new
    posthog.define_singleton_method(:token) { "phc_test" }
    posthog.define_singleton_method(:deliver) { |_payload| flunk "PostHog was called" }

    assert_not posthog.configured?
    assert_nil posthog.page_viewed(users(:mariano), "faq")
  end
end
