require "test_helper"

class SessionTest < ActiveSupport::TestCase
  setup do
    freeze_time
    @session = users(:mariano).sessions.create!
  end

  test "it lasts twenty minutes from its last use" do
    travel 5.minutes

    assert_equal 15.minutes.to_i, @session.seconds_left
    assert_not @session.expired?
  end

  test "it's over after twenty minutes without use" do
    travel Session::TIMEOUT

    assert_equal 0, @session.seconds_left
    assert @session.expired?
  end

  test "using it starts the twenty minutes again" do
    travel 19.minutes
    @session.used
    travel 19.minutes

    assert_equal 1.minute.to_i, @session.seconds_left
  end
end
