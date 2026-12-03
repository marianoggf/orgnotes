# Every page needs a signed-in user. A database-backed session, found through a signed cookie, as the Rails 8
# authentication generator does it, without the password parts: signing in is Google's job (SessionsController).
# After Google the session is locked until the user's PIN opens it, and 20 minutes without use lock it again
# (decisions 70 and 77): a locked session only reaches the PIN's pages. Each request on an open one counts as use.
module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :require_authentication
    before_action :require_unlocked_session
    helper_method :authenticated?
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
      allow_locked_access(**options)
    end

    def allow_locked_access(**options)
      skip_before_action :require_unlocked_session, **options
    end
  end

  private
    def authenticated?
      resume_session.present? && !Current.session.locked?
    end

    def require_authentication
      resume_session || request_authentication
    end

    def require_unlocked_session
      Current.session.locked? ? request_unlock : Current.session.used
    end

    def resume_session
      Current.session ||= find_session_by_cookie
    end

    def find_session_by_cookie
      Session.find_by(id: cookies.signed[:session_id]) if cookies.signed[:session_id]
    end

    def request_authentication
      session[:return_to_after_authenticating] = request.url
      redirect_to new_session_path
    end

    # To choose the PIN the first time, or to type it, and then back to the page. A save in the background isn't a
    # page to come back to.
    def request_unlock
      session[:return_to_after_authenticating] = request.url if request.get? && request.format.html?
      redirect_to pin_entry_path
    end

    def pin_entry_path
      Current.user.pin_digest? ? new_unlock_path : new_pin_path
    end

    def after_authentication_url
      session.delete(:return_to_after_authenticating) || root_url
    end

    def start_new_session_for(user, developer: false)
      user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip, developer: developer).tap do |session|
        Current.session = session
        cookies.signed.permanent[:session_id] = { value: session.id, httponly: true, same_site: :lax }
      end
    end

    def terminate_session
      Current.session.destroy
      cookies.delete(:session_id)
    end
end
