# The PIN, typed on every sign-in with Google and after 20 minutes without use (decision 76), and back to the page.
# A wrong one says how many tries are left; the last one ends the session, back to the sign-in.
class UnlocksController < ApplicationController
  allow_locked_access
  before_action :require_pin

  def new
    redirect_to after_authentication_url unless Current.session.locked?
  end

  def create
    if Current.session.unlock(params[:pin].to_s)
      redirect_to after_authentication_url
    elsif Current.session.destroyed?
      cookies.delete(:session_id)
      redirect_to new_session_path, alert: t(".too_many")
    else
      render :new, status: :unprocessable_entity
    end
  end

  private
    def require_pin
      redirect_to new_pin_path unless Current.user.pin_digest?
    end
end
