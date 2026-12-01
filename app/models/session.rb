# Signed in, on one browser. It closes itself after 20 minutes without use (decision 70): every page or save counts
# as use, and the page warns a minute before (the session controller in JavaScript).
class Session < ApplicationRecord
  TIMEOUT = 20.minutes

  belongs_to :user

  attribute :last_active_at, default: -> { Time.current }

  def used
    update!(last_active_at: Time.current)
  end

  def expired?
    seconds_left.zero?
  end

  def seconds_left
    [ (last_active_at + TIMEOUT - Time.current).floor, 0 ].max
  end
end
