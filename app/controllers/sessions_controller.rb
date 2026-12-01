# Signing in is Google's (OmniAuth, config/initializers/omniauth.rb): it comes back to create.
# In development there's also OmniAuth's developer strategy, so the app can be used without a Google client.
# Show tells the page how many seconds the session has left (0 once it's over) without counting as use: the page asks
# before warning, since a save in the background may have used it since. Update is "Seguir conectado", which uses it.
class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[new create show]

  def new
    redirect_to root_path if authenticated?
  end

  def create
    if user = User.from_omniauth(request.env["omniauth.auth"])
      start_new_session_for user
      redirect_to after_authentication_url
    else
      redirect_to new_session_path, alert: t(".not_allowed")
    end
  end

  def show
    render json: { seconds_left: find_session_by_cookie&.seconds_left || 0 }
  end

  def update
    head :no_content
  end

  def destroy
    terminate_session
    redirect_to new_session_path
  end
end
