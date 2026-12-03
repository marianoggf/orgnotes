# Signing in is Google's (OmniAuth, config/initializers/omniauth.rb): it comes back to create, and the new session
# asks for the PIN (decision 77). In development there's also OmniAuth's developer strategy, so the app can be used
# without a Google client, with no PIN (decision 88). Show tells the page how many seconds are left before it locks (0 once it has) without
# counting as use: the page asks before opening itself again, since a save in the background may have used it since.
# Destroy is Cerrar sesión, also from the PIN's pages.
class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[new create show]
  allow_locked_access only: :destroy

  def new
    redirect_to root_path if resume_session
  end

  def create
    if user = User.from_omniauth(request.env["omniauth.auth"])
      if start_new_session_for(user, developer: request.env["omniauth.auth"].provider == "developer").developer?
        redirect_to after_authentication_url
      else
        redirect_to pin_entry_path
      end
    else
      redirect_to new_session_path, alert: t(".not_allowed")
    end
  end

  def show
    render json: { seconds_left: find_session_by_cookie&.seconds_left || 0 }
  end

  def destroy
    terminate_session
    redirect_to new_session_path
  end
end
