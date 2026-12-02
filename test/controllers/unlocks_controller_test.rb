require "test_helper"

class UnlocksControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano), pin: false }

  test "it asks for the PIN, under a lock, with a way out" do
    get new_unlock_url

    assert_response :success
    assert_select ".pin .sign-in-lock svg"
    assert_select ".pin h1", text: I18n.t("unlocks.new.title")
    assert_select ".pin-field input[type=password][name=pin][autofocus]"
    assert_select ".pin .note.alert", count: 0
    assert_select ".pin-forgot", text: I18n.t("unlocks.new.forgot")
    assert_select "form[action='#{session_path}'] button", text: I18n.t("me.sign_out")
    assert_select "[data-controller~='session']", count: 0
  end

  test "the right PIN opens the session" do
    post unlock_url, params: { pin: "1234" }

    assert_redirected_to root_url
    follow_redirect!
    assert_response :success
  end

  test "a wrong one says how many tries are left" do
    post unlock_url, params: { pin: "9999" }

    assert_response :unprocessable_entity
    assert_select ".note.alert", text: I18n.t("unlocks.new.wrong", count: 4)
    get root_url
    assert_redirected_to new_unlock_url
  end

  test "the fifth wrong one ends the session, and the sign-in page says why" do
    4.times { post unlock_url, params: { pin: "9999" } }
    assert_select ".note.alert", text: I18n.t("unlocks.new.wrong", count: 1)

    assert_difference "Session.count", -1 do
      post unlock_url, params: { pin: "9999" }
    end
    assert_redirected_to new_session_url
    follow_redirect!
    assert_select "p.note.alert", text: I18n.t("unlocks.create.too_many")
    get root_url
    assert_redirected_to new_session_url
  end

  test "signing in with Google again doesn't open a session that waits for its PIN" do
    sign_in_as users(:mariano), pin: false

    get root_url

    assert_redirected_to new_unlock_url
  end

  test "an open session has nothing to unlock" do
    post unlock_url, params: { pin: "1234" }

    get new_unlock_url

    assert_redirected_to root_url
  end

  test "without a PIN yet, it sends them to choose one" do
    users(:mariano).update_columns(pin_digest: nil)

    get new_unlock_url

    assert_redirected_to new_pin_url
  end
end
