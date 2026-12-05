# Sends a visit to PostHog away from the request, so a slow PostHog never slows a page (Posthog#page_viewed).
class PageViewJob < ApplicationJob
  def perform(user, page, organization_id: nil, topic_id: nil, at: Time.current)
    Posthog.new.page_viewed(user, page, organization_id: organization_id, topic_id: topic_id, at: at)
  end
end
