require "test_helper"

class ApplicationCable::ConnectionTest < ActionCable::Connection::TestCase
  setup do
    @session = users(:mariano).sessions.create!
    cookies.signed[:session_id] = @session.id
  end

  test "an open session gets live updates" do
    @session.unlock("1234")

    connect

    assert_equal users(:mariano), connection.current_user
  end

  test "a session waiting for its PIN gets none" do
    assert_reject_connection { connect }
  end

  test "a session locked after twenty minutes without use gets none" do
    @session.unlock("1234")

    travel Session::TIMEOUT do
      assert_reject_connection { connect }
    end
  end
end
