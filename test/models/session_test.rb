require "test_helper"

class SessionTest < ActiveSupport::TestCase
  setup do
    freeze_time
    @session = users(:mariano).sessions.create!
  end

  test "it starts locked, until the PIN" do
    assert @session.locked?
    assert_equal 0, @session.seconds_left

    assert @session.unlock("7391")
    assert_not @session.locked?
    assert_equal Session::TIMEOUT.to_i, @session.seconds_left
  end

  test "the developer strategy's never locks, with no PIN" do
    session = users(:mariano).sessions.create!(developer: true)

    assert_not session.locked?
    travel Session::TIMEOUT + 1.hour
    assert_not session.locked?
  end

  test "it lasts twenty minutes from its last use" do
    @session.unlock("7391")
    travel 5.minutes

    assert_equal 15.minutes.to_i, @session.seconds_left
    assert_not @session.locked?
  end

  test "it locks after twenty minutes without use, and the PIN opens it again" do
    @session.unlock("7391")
    travel Session::TIMEOUT

    assert_equal 0, @session.seconds_left
    assert @session.locked?

    @session.unlock("7391")
    assert_not @session.locked?
  end

  test "using it starts the twenty minutes again" do
    @session.unlock("7391")
    travel 19.minutes
    @session.used
    travel 19.minutes

    assert_equal 1.minute.to_i, @session.seconds_left
  end

  test "a wrong PIN keeps it locked and counts" do
    assert_not @session.unlock("9999")

    assert @session.locked?
    assert_equal 1, @session.pin_failures
    assert_equal 4, @session.pin_tries_left
  end

  test "the right PIN forgets the wrong ones" do
    2.times { @session.unlock("9999") }
    @session.unlock("7391")

    assert_equal 0, @session.pin_failures
  end

  test "five wrong PINs in a row end it" do
    4.times { @session.unlock("9999") }
    assert_not @session.destroyed?

    @session.unlock("9999")
    assert @session.destroyed?
    assert_not Session.exists?(@session.id)
  end
end
