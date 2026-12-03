# Signed in, on one browser. It starts locked: the user's PIN opens it, after Google (decision 77). Twenty minutes
# without use lock it again (decision 70): every page or save counts as use, and the page opens itself again then, so
# it lands on the PIN. Five wrong PINs in a row end it. One started with the developer strategy, in development, has
# no PIN and never locks (decision 88).
class Session < ApplicationRecord
  TIMEOUT = 20.minutes
  PIN_TRIES = 5

  belongs_to :user

  attribute :last_active_at, default: -> { Time.current }

  def used
    update!(last_active_at: Time.current)
  end

  def locked?
    !developer? && (unlocked_at.nil? || seconds_left.zero?)
  end

  def seconds_left
    return 0 unless unlocked_at

    [ (last_active_at + TIMEOUT - Time.current).floor, 0 ].max
  end

  # True when the PIN is the user's. A wrong one counts, and the last allowed destroys the session.
  def unlock(pin)
    if user.authenticate_pin(pin)
      update!(unlocked_at: Time.current, last_active_at: Time.current, pin_failures: 0)
    else
      increment!(:pin_failures)
      destroy if pin_failures >= PIN_TRIES
      false
    end
  end

  def pin_tries_left
    PIN_TRIES - pin_failures
  end
end
