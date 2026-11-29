require "test_helper"

class OAuth::ClientTest < ActiveSupport::TestCase
  test "a public client registers without a secret, a confidential one gets one, shown only then" do
    public_client = OAuth::Client.create!(name: "Claude Code", redirect_uris: [ "http://127.0.0.1:3118/callback" ], token_endpoint_auth_method: "none")
    confidential = OAuth::Client.create!(name: "", redirect_uris: [ "https://claude.ai/api/mcp/auth_callback" ])

    assert_nil public_client.secret_digest
    assert_not public_client.registration.key?(:client_secret)
    assert_equal "none", public_client.registration[:token_endpoint_auth_method]
    assert_equal "Claude", confidential.name
    assert_equal OAuth.digest(confidential.registration[:client_secret]), confidential.secret_digest
    assert_equal "client_secret_basic", confidential.registration[:token_endpoint_auth_method]
    assert_nil OAuth::Client.find(confidential.id).secret
  end

  test "it sends the user back only over https, or plain http to this machine" do
    [ "http://localhost:1234/cb", "http://[::1]:1234/cb", "https://claude.ai/api/mcp/auth_callback" ].each do |uri|
      assert OAuth::Client.new(redirect_uris: [ uri ]).valid?, uri
    end
    [ "http://claude.ai/cb", "javascript:alert(1)", "https://claude.ai/cb#x", "nota uri" ].each do |uri|
      assert_not OAuth::Client.new(redirect_uris: [ uri ]).valid?, uri
    end
    assert_not OAuth::Client.new(redirect_uris: []).valid?
    assert_not OAuth::Client.new(redirect_uris: [ "https://claude.ai/cb" ], token_endpoint_auth_method: "private_key_jwt").valid?
  end

  test "a public client needs only its id, a confidential one its secret too" do
    assert_equal oauth_clients(:claude_code), OAuth::Client.authenticate("claude-code-client", nil)
    assert_equal oauth_clients(:claude_web), OAuth::Client.authenticate("claude-web-client", "secreto")
    assert_nil OAuth::Client.authenticate("claude-web-client", "otro")
    assert_nil OAuth::Client.authenticate("nadie", nil)
  end
end
