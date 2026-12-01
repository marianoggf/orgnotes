require "test_helper"

class ApplicationCable::ConnectionTest < ActionCable::Connection::TestCase
  setup { @session = users(:mariano).sessions.create! }

  test "a signed-in session gets live updates" do
    cookies.signed[:session_id] = @session.id

    connect

    assert_equal users(:mariano), connection.current_user
  end

  test "an expired session gets none" do
    cookies.signed[:session_id] = @session.id

    travel Session::TIMEOUT do
      assert_reject_connection { connect }
    end
  end
end
