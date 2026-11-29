require "test_helper"

class OAuth::DiscoveryTest < ActionDispatch::IntegrationTest
  test "the MCP endpoint's metadata names it as the resource and this app as its server, from the request's address" do
    get "/.well-known/oauth-protected-resource/mcp"

    assert_response :success
    assert_equal({ "resource" => "http://www.example.com/mcp", "authorization_servers" => [ "http://www.example.com" ] },
      response.parsed_body.slice("resource", "authorization_servers"))
    get "/.well-known/oauth-protected-resource"
    assert_response :success
  end

  test "the server's metadata says where to register, ask and trade, with PKCE S256" do
    get "/.well-known/oauth-authorization-server"

    body = response.parsed_body
    assert_equal "http://www.example.com", body["issuer"]
    assert_equal "http://www.example.com/oauth/authorization/new", body["authorization_endpoint"]
    assert_equal "http://www.example.com/oauth/token", body["token_endpoint"]
    assert_equal "http://www.example.com/oauth/clients", body["registration_endpoint"]
    assert_equal [ "S256" ], body["code_challenge_methods_supported"]
    assert_equal %w[ authorization_code refresh_token ], body["grant_types_supported"]
  end
end
