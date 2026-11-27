# Signing in is Google's (OmniAuth, config/initializers/omniauth.rb): it comes back to create.
# In development there's also OmniAuth's developer strategy, so the app can be used without a Google client.
class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[new create]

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

  def destroy
    terminate_session
    redirect_to new_session_path
  end
end
