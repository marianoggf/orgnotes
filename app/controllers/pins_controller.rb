# The PIN chosen the first time someone comes in, after Google (decision 76): typed, then typed again to confirm it.
# Only while they have none: changing it would let whoever finds a computer left open pick their own.
class PinsController < ApplicationController
  allow_locked_access
  before_action :require_no_pin

  def new
  end

  def create
    pin = params.expect(user: %i[ pin pin_confirmation ])
    if Current.user.update(pin)
      Current.session.unlock(pin[:pin])
      redirect_to after_authentication_url, notice: t(".saved")
    else
      @failed = true
      render :new, status: :unprocessable_entity
    end
  end

  private
    def require_no_pin
      redirect_to new_unlock_path if Current.user.pin_digest?
    end
end
