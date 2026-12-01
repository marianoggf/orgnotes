require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test "every page needs signing in, and you come back to it after" do
    get root_url(q: "campo")

    assert_redirected_to new_session_url

    sign_in_as users(:mariano)
    assert_redirected_to root_url(q: "campo")
  end

  test "the sign-in page says it's private" do
    get new_session_url

    assert_select "title", text: "#{I18n.t("sessions.new.title")} · #{I18n.t("app.name")}"
    assert_select ".sign-in .sign-in-lock svg"
    assert_select ".sign-in h1", text: I18n.t("sessions.new.title")
    assert_select ".sign-in .sign-in-sub", text: I18n.t("sessions.new.private")
  end

  test "the sign-in page says when Google isn't configured" do
    with_google_sign_in(false) { get new_session_url }

    assert_response :success
    assert_select "p.note", text: I18n.t("sessions.new.not_configured")
    assert_select "form[action='/auth/google_oauth2']", count: 0
  end

  test "the sign-in page has Google's button once it's configured" do
    with_google_sign_in(true) { get new_session_url }

    assert_select "form[action='/auth/google_oauth2'][method=post] button.btn-google", text: I18n.t("sessions.new.google")
  end

  test "signing in starts a session" do
    assert_difference "Session.count" do
      sign_in_as users(:mariano)
    end

    assert_redirected_to root_url
    assert cookies[:session_id].present?
    follow_redirect!
    assert_response :success
  end

  test "an email that isn't allowed stays out" do
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth(email: "someone@example.com")

    assert_no_difference "Session.count" do
      get omniauth_callback_path(:google_oauth2)
    end
    assert_redirected_to new_session_url
    follow_redirect!
    assert_select "p.note.alert", text: I18n.t("sessions.create.not_allowed")
  end

  test "when Google fails it says so" do
    get "/auth/failure", params: { message: "invalid_credentials", strategy: "google_oauth2" }

    assert_select "p.note.alert", text: I18n.t("sessions.new.failed")
  end

  test "signing out ends the session" do
    sign_in_as users(:mariano)

    assert_difference "Session.count", -1 do
      delete session_url
    end
    assert_redirected_to new_session_url
    get root_url
    assert_redirected_to new_session_url
  end

  test "the sign-in page sends you on when you're already in" do
    sign_in_as users(:mariano)

    get new_session_url

    assert_redirected_to root_url
  end

  test "twenty minutes without use end the session, and the sign-in page says why" do
    sign_in_as users(:mariano)

    travel Session::TIMEOUT + 1.second do
      assert_difference "Session.count", -1 do
        get root_url
      end
      assert_redirected_to new_session_url
      follow_redirect!
      assert_select "p.note.alert", text: I18n.t("sessions.expired")
    end
  end

  test "every page counts as use" do
    freeze_time
    sign_in_as users(:mariano)

    travel 15.minutes
    get root_url
    travel 15.minutes
    get root_url

    assert_response :success
  end

  test "how long is left doesn't count as use" do
    freeze_time
    sign_in_as users(:mariano)

    travel 5.minutes
    get session_url
    assert_equal 15.minutes.to_i, response.parsed_body["seconds_left"]

    travel 15.minutes
    get session_url
    assert_equal 0, response.parsed_body["seconds_left"]
  end

  test "how long is left is nothing without a session" do
    get session_url

    assert_response :success
    assert_equal 0, response.parsed_body["seconds_left"]
  end

  test "Seguir conectado keeps the session" do
    freeze_time
    sign_in_as users(:mariano)

    travel 19.minutes
    patch session_url
    assert_response :no_content
    travel 19.minutes
    get root_url

    assert_response :success
  end

  test "every page carries the warning, with the time left" do
    freeze_time
    sign_in_as users(:mariano)
    follow_redirect!

    assert_select "[data-controller='modal session'][data-session-url-value='#{session_path}'][data-session-seconds-left-value='#{Session::TIMEOUT.to_i}']" do
      assert_select "dialog#session-modal .modal-title", text: I18n.t("sessions.timeout.title")
      assert_select ".modal-foot button[autofocus]", text: I18n.t("sessions.timeout.stay")
    end
  end

  test "the sign-in page has no warning" do
    get new_session_url

    assert_select "[data-controller~='session']", count: 0
  end

  private
    # Whether Google's button shows depends on the credentials, so each test sets it.
    def with_google_sign_in(enabled)
      configured = Rails.configuration.x.google_sign_in
      Rails.configuration.x.google_sign_in = enabled
      yield
    ensure
      Rails.configuration.x.google_sign_in = configured
    end
end
