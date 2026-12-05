class ApplicationController < ActionController::Base
  include Authentication

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  # Who sees the development panel (decision 101): only on a local machine, and only the developer strategy's session
  # or Mariano's own.
  DEV_PANEL_USER = "marianoggf@gmail.com".freeze

  helper_method :dev_panel?

  private
    # Counts a visit to a page in PostHog (decision 118), but not Turbo's prefetch, which asks for a page as soon as
    # the mouse rests on its link.
    def record_page_view(page, organization: nil, topic: nil)
      return if request.headers["X-Sec-Purpose"] == "prefetch"

      PageViewJob.perform_later(Current.user, page, organization_id: organization&.id, topic_id: topic&.id, at: Time.current)
    end

    def dev_panel?
      Rails.env.local? && authenticated? && (Current.session.developer? || Current.user.email == DEV_PANEL_USER)
    end
end
