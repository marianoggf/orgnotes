require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test "every page needs signing in, and you come back to it after" do
    get root_url(q: "campo")

    assert_redirected_to new_session_url

    sign_in_as users(:mariano)
    assert_redirected_to root_url(q: "campo")
  end

  test "the sign-in page asks to sign in, under a lock" do
    get new_session_url

    assert_select "title", text: "#{I18n.t("sessions.new.title")} · #{I18n.t("app.name")}"
    assert_select ".sign-in .sign-in-lock svg"
    assert_select ".sign-in h1", text: I18n.t("sessions.new.title")
    assert_select ".sign-in-sub", false
  end

  test "a card's link opened without a session previews the app, and nothing of the card" do
    get topic_url(topics(:papers))
    follow_redirect!

    assert_select "meta[property='og:title'][content='Affari Ferrari']"
    assert_select "meta[property='og:description'][content='Lo que sabemos de las empresas de la familia.']"
    assert_select "meta[property='og:image'][content$='.png']"
    assert_select "meta[content*='Papeles']", false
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

  test "signing in starts a session, locked until the PIN" do
    assert_difference "Session.count" do
      sign_in_as users(:mariano), pin: false
    end

    assert_redirected_to new_unlock_url
    assert cookies[:session_id].present?
    get root_url
    assert_redirected_to new_unlock_url

    post unlock_url, params: { pin: "7391" }
    assert_redirected_to root_url
    follow_redirect!
    assert_response :success
  end

  test "signing in with the developer strategy asks for no PIN, and never locks" do
    users(:mariano).update_columns(pin_digest: nil)
    auth = OmniAuth::AuthHash.new(provider: "developer", uid: "mariano@example.com", info: { email: users(:mariano).email, name: "Mariano" })

    with_allowed_email(users(:mariano).email) do
      assert_difference "Session.count" do
        get omniauth_callback_path(:developer), env: { "omniauth.auth" => auth }
      end
    end

    assert_redirected_to root_url
    follow_redirect!
    assert_response :success
    assert_select "[data-controller~='session']", count: 0
    travel Session::TIMEOUT + 1.hour do
      get root_url
      assert_response :success
    end
  end

  test "the first time, signing in asks to choose the PIN" do
    users(:mariano).update_columns(pin_digest: nil)

    sign_in_as users(:mariano), pin: false

    assert_redirected_to new_pin_url
  end

  test "signing out works with the session locked too" do
    sign_in_as users(:mariano), pin: false

    assert_difference "Session.count", -1 do
      delete session_url
    end
    assert_redirected_to new_session_url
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

  test "the sign-in page sends a locked session to its PIN" do
    sign_in_as users(:mariano), pin: false

    get new_session_url

    assert_redirected_to root_url
    follow_redirect!
    assert_redirected_to new_unlock_url
  end

  test "twenty minutes without use lock the session, and the PIN takes you back to the page" do
    sign_in_as users(:mariano)
    organization = organizations(:aldea)

    travel Session::TIMEOUT + 1.second do
      assert_no_difference "Session.count" do
        get organization_url(organization)
      end
      assert_redirected_to new_unlock_url

      post unlock_url, params: { pin: "7391" }
      assert_redirected_to organization_url(organization)
    end
  end

  test "a save in the background while locked isn't the page to come back to" do
    sign_in_as users(:mariano)

    travel Session::TIMEOUT + 1.second do
      get organization_url(organizations(:aldea))
      patch organization_url(organizations(:aldea)), params: { organization: { name: "Otra" } }
      assert_redirected_to new_unlock_url
      assert_equal "Aldea S.A.", organizations(:aldea).reload.name

      post unlock_url, params: { pin: "7391" }
      assert_redirected_to organization_url(organizations(:aldea))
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

  test "how long is left is nothing while it waits for the PIN" do
    sign_in_as users(:mariano), pin: false

    get session_url

    assert_equal 0, response.parsed_body["seconds_left"]
  end

  test "every page watches the time left, with no warning" do
    freeze_time
    sign_in_as users(:mariano)
    follow_redirect!

    assert_select "[data-controller='session'][data-session-url-value='#{session_path}'][data-session-seconds-left-value='#{Session::TIMEOUT.to_i}']"
    assert_select "#session-modal", count: 0
  end

  test "the sign-in page and the PIN do not watch it" do
    get new_session_url
    assert_select "[data-controller~='session']", count: 0

    sign_in_as users(:mariano), pin: false
    follow_redirect!
    assert_select "[data-controller~='session']", count: 0
  end

  private
    def with_allowed_email(email)
      allowed = Rails.configuration.x.allowed_emails
      Rails.configuration.x.allowed_emails = allowed | [ email ]
      yield
    ensure
      Rails.configuration.x.allowed_emails = allowed
    end

    # Whether Google's button shows depends on the credentials, so each test sets it.
    def with_google_sign_in(enabled)
      configured = Rails.configuration.x.google_sign_in
      Rails.configuration.x.google_sign_in = enabled
      yield
    ensure
      Rails.configuration.x.google_sign_in = configured
    end
end
