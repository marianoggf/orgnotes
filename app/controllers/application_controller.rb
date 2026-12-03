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
    def dev_panel?
      Rails.env.local? && authenticated? && (Current.session.developer? || Current.user.email == DEV_PANEL_USER)
    end
end
