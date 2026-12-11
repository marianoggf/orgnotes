require "test_helper"

class Settings::ProposalsControllerTest < ActionDispatch::IntegrationTest
  test "Mariano turns the proposals on for everyone, and off again" do
    sign_in_as users(:mariano)

    patch settings_proposals_url, params: { setting: { proposals: true } }

    assert_redirected_to settings_url
    assert Setting.proposals?

    patch settings_proposals_url, params: { setting: { proposals: false } }

    assert_not Setting.proposals?
  end

  test "the developer strategy's session turns them on, whoever signed in" do
    email = users(:ana).email
    auth = OmniAuth::AuthHash.new(provider: "developer", uid: email, info: { email: email, name: "Ana" })
    allowed = Rails.configuration.x.allowed_emails
    Rails.configuration.x.allowed_emails = allowed | [ email ]
    get omniauth_callback_path(:developer), env: { "omniauth.auth" => auth }
    Rails.configuration.x.allowed_emails = allowed

    patch settings_proposals_url, params: { setting: { proposals: true } }

    assert_redirected_to settings_url
    assert Setting.proposals?
  end

  test "anyone else can't" do
    sign_in_as users(:ana)

    patch settings_proposals_url, params: { setting: { proposals: true } }

    assert_response :not_found
    assert_not Setting.proposals?
  end
end
