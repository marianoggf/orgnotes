class ApplicationController < ActionController::Base
  include Authentication

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  # Mariano, who sees the development panel on a local machine (decision 101) and flips the app's switches anywhere
  # (decision 125), as the developer strategy's session does.
  MARIANO = "marianoggf@gmail.com".freeze

  helper_method :dev_panel?, :switches?, :proposals?

  before_action { Current.tab = request.headers["X-Card-Tab"].presence }

  private
    # Counts a visit to a page in PostHog (decision 118), but not Turbo's prefetch, which asks for a page as soon as
    # the mouse rests on its link.
    def record_page_view(page, organization: nil, topic: nil)
      return if request.headers["X-Sec-Purpose"] == "prefetch"

      PageViewJob.perform_later(Current.user, page, organization_id: organization&.id, topic_id: topic&.id, at: Time.current)
    end

    def dev_panel?
      Rails.env.local? && switches?
    end

    # Who changes the app's settings for everyone, from Configuración (decision 125).
    def switches?
      authenticated? && (Current.session.developer? || Current.user.email == MARIANO)
    end

    # Whether the assistant's proposals are offered (decision 125).
    def proposals?
      Setting.proposals?
    end
end
