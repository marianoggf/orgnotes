require "test_helper"

class OAuth::ClientsControllerTest < ActionDispatch::IntegrationTest
  test "a client registers itself and gets its id, and a secret when it's confidential" do
    assert_difference "OAuth::Client.count", 2 do
      post oauth_clients_url, params: { client_name: "Claude Code (orgnotes)", redirect_uris: [ "http://localhost:3118/callback" ],
        token_endpoint_auth_method: "none", grant_types: %w[ authorization_code refresh_token ] }, as: :json
      assert_response :created
      assert_equal [ "Claude Code (orgnotes)", [ "http://localhost:3118/callback" ], "none" ],
        response.parsed_body.values_at("client_name", "redirect_uris", "token_endpoint_auth_method")
      assert_nil response.parsed_body["client_secret"]

      post oauth_clients_url, params: { redirect_uris: [ "https://claude.ai/api/mcp/auth_callback" ], token_endpoint_auth_method: "client_secret_post" }, as: :json
      assert response.parsed_body["client_secret"].present?
    end
    assert OAuth::Client.find_by(uid: response.parsed_body["client_id"])
  end

  test "an address it can't send the user back to is refused" do
    assert_no_difference "OAuth::Client.count" do
      post oauth_clients_url, params: { redirect_uris: [ "http://evil.example.com/cb" ] }, as: :json
    end
    assert_response :bad_request
    assert_equal "invalid_redirect_uri", response.parsed_body["error"]

    post oauth_clients_url, params: { redirect_uris: [ "https://claude.ai/cb" ], token_endpoint_auth_method: "private_key_jwt" }, as: :json
    assert_equal "invalid_client_metadata", response.parsed_body["error"]
  end
end
