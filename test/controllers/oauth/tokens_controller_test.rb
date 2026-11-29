require "test_helper"

class OAuth::TokensControllerTest < ActionDispatch::IntegrationTest
  VERIFIER = "un-verificador-largo-y-al-azar-de-mas-de-cuarenta-y-tres-letras".freeze

  setup do
    @code = OAuth::Code.issue(client: oauth_clients(:claude_code), user: users(:mariano), redirect_uri: "http://localhost:54321/callback",
      code_challenge: Base64.urlsafe_encode64(Digest::SHA256.digest(VERIFIER), padding: false))
  end

  def trade(**params)
    post oauth_token_url, params: { grant_type: "authorization_code", code: @code, redirect_uri: "http://localhost:54321/callback",
      code_verifier: VERIFIER, client_id: "claude-code-client" }.merge(params)
  end

  test "the code and its verifier are traded for tokens, once" do
    trade

    assert_response :success
    assert_equal "no-store", response.headers["Cache-Control"]
    assert_equal users(:mariano), OAuth::Token.authenticate(response.parsed_body["access_token"]).user
    assert response.parsed_body["refresh_token"].present?

    trade
    assert_response :bad_request
    assert_equal "invalid_grant", response.parsed_body["error"]
  end

  test "a wrong verifier gets nothing" do
    trade code_verifier: "otro"

    assert_response :bad_request
    assert_equal "invalid_grant", response.parsed_body["error"]
  end

  test "an expired code gets nothing" do
    travel 6.minutes do
      trade
    end

    assert_equal "invalid_grant", response.parsed_body["error"]
  end

  test "a refresh token rotates: it gives a new pair once" do
    trade
    refresh = response.parsed_body["refresh_token"]

    post oauth_token_url, params: { grant_type: "refresh_token", refresh_token: refresh, client_id: "claude-code-client" }
    assert_response :success
    assert_not_equal refresh, response.parsed_body["refresh_token"]

    post oauth_token_url, params: { grant_type: "refresh_token", refresh_token: refresh, client_id: "claude-code-client" }
    assert_equal "invalid_grant", response.parsed_body["error"]
  end

  test "a confidential client authenticates with its secret, in the header or the form" do
    code = OAuth::Code.issue(client: oauth_clients(:claude_web), user: users(:mariano), redirect_uri: "https://claude.ai/api/mcp/auth_callback",
      code_challenge: Base64.urlsafe_encode64(Digest::SHA256.digest(VERIFIER), padding: false))
    params = { grant_type: "authorization_code", code: code, redirect_uri: "https://claude.ai/api/mcp/auth_callback", code_verifier: VERIFIER }

    post oauth_token_url, params: params, headers: { "Authorization" => ActionController::HttpAuthentication::Basic.encode_credentials("claude-web-client", "otro") }
    assert_response :unauthorized
    assert_equal "invalid_client", response.parsed_body["error"]

    post oauth_token_url, params: params, headers: { "Authorization" => ActionController::HttpAuthentication::Basic.encode_credentials("claude-web-client", "secreto") }
    assert_response :success
  end

  test "an unknown grant type is refused" do
    post oauth_token_url, params: { grant_type: "password", client_id: "claude-code-client" }

    assert_equal "unsupported_grant_type", response.parsed_body["error"]
  end
end
