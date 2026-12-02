require "test_helper"

class PinsControllerTest < ActionDispatch::IntegrationTest
  setup do
    users(:mariano).update_columns(pin_digest: nil)
    sign_in_as users(:mariano), pin: false
  end

  test "the first time it welcomes them, says what the PIN is for, and asks for it twice" do
    get new_pin_url

    assert_response :success
    assert_select ".pin h1", text: I18n.t("pins.new.welcome", name: "Mariano")
    assert_select ".pin-why li", 3
    assert_select ".pin-step", 2
    assert_select ".pin-step:not([hidden]) input[type=password][name='user[pin]'][inputmode=numeric][maxlength='4']"
    assert_select ".pin-step[hidden] input[type=password][name='user[pin_confirmation]']"
    assert_select ".pin-boxes i", 8
    assert_select "[data-controller~='session']", count: 0
    assert_select "footer.site-foot", count: 0
  end

  test "choosing it opens the session and goes back to the page, saying it was saved" do
    get organization_url(organizations(:aldea))

    post pin_url, params: { user: { pin: "4821", pin_confirmation: "4821" } }

    assert_redirected_to organization_url(organizations(:aldea))
    assert users(:mariano).reload.authenticate_pin("4821")
    follow_redirect!
    assert_response :success
    assert_select ".toast", text: I18n.t("pins.create.saved")
  end

  test "two different PINs say so and ask again" do
    post pin_url, params: { user: { pin: "4821", pin_confirmation: "4812" } }

    assert_response :unprocessable_entity
    assert_select ".note.alert", text: I18n.t("pins.new.mismatch")
    assert_not users(:mariano).reload.pin_digest?
    get root_url
    assert_redirected_to new_pin_url
  end

  test "an easy one says so only once chosen, and asks for another" do
    get new_pin_url
    assert_select ".pin", text: /#{I18n.t("pins.new.easy")}/, count: 0
    assert_select ".pin-step:not([hidden]) .note.alert[hidden][data-pin-target=alert]", text: ""
    assert_select "form[data-pin-easy-value='#{User::EASY_PINS.to_json}'][data-pin-easy-message-value='#{I18n.t("pins.new.easy")}']"

    post pin_url, params: { user: { pin: "1111", pin_confirmation: "1111" } }

    assert_response :unprocessable_entity
    assert_select ".note.alert", text: I18n.t("pins.new.easy")
    assert_not users(:mariano).reload.pin_digest?
  end

  test "it has to be four numbers" do
    post pin_url, params: { user: { pin: "48a1", pin_confirmation: "48a1" } }

    assert_response :unprocessable_entity
    assert_select ".note.alert", text: I18n.t("pins.new.invalid")
  end

  test "once there is one, it can't be chosen again: it's asked for instead" do
    users(:mariano).update!(pin: "7391", pin_confirmation: "7391")

    get new_pin_url
    assert_redirected_to new_unlock_url

    post pin_url, params: { user: { pin: "4821", pin_confirmation: "4821" } }
    assert_redirected_to new_unlock_url
    assert users(:mariano).reload.authenticate_pin("7391")
  end

  test "it needs a session" do
    delete session_url

    get new_pin_url

    assert_redirected_to new_session_url
  end
end
