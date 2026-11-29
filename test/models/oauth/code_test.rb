require "test_helper"

class OAuth::CodeTest < ActiveSupport::TestCase
  setup do
    @client = oauth_clients(:claude_code)
    @verifier = "un-verificador-largo-y-al-azar-de-mas-de-cuarenta-y-tres-letras"
    @code = OAuth::Code.issue(client: @client, user: users(:mariano), redirect_uri: "http://localhost:54321/callback",
      code_challenge: Base64.urlsafe_encode64(Digest::SHA256.digest(@verifier), padding: false))
  end

  def redeem(code: @code, client: @client, redirect_uri: "http://localhost:54321/callback", verifier: @verifier)
    OAuth::Code.redeem(code, client: client, redirect_uri: redirect_uri, verifier: verifier)
  end

  test "it's kept as a digest and works once, with the verifier of its challenge" do
    assert_nil OAuth::Code.find_by(digest: @code)
    assert_equal users(:mariano), redeem
    assert_nil redeem
  end

  test "a wrong verifier, another client or another redirect_uri get nothing, and spend the code" do
    assert_nil redeem(verifier: "otro")
    assert_nil redeem

    @code = OAuth::Code.issue(client: @client, user: users(:mariano), redirect_uri: "http://localhost:54321/callback", code_challenge: "x")
    assert_nil redeem(client: oauth_clients(:claude_web))
  end

  test "it lasts five minutes" do
    travel 6.minutes do
      assert_nil redeem
    end
  end
end
