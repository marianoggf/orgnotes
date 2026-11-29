require "test_helper"

class OAuth::TokenTest < ActiveSupport::TestCase
  setup do
    @client = oauth_clients(:claude_code)
    @tokens = OAuth::Token.issue(client: @client, user: users(:mariano))
  end

  test "an access token is kept as a digest, works for an hour, and only while its user is allowed in" do
    assert_equal({ token_type: "Bearer", expires_in: 3600, scope: "cards" }, @tokens.slice(:token_type, :expires_in, :scope))
    assert_nil OAuth::Token.find_by(access_digest: @tokens[:access_token])
    assert_equal users(:mariano), OAuth::Token.authenticate(@tokens[:access_token]).user
    assert_nil OAuth::Token.authenticate(@tokens[:refresh_token])

    travel 61.minutes do
      assert_nil OAuth::Token.authenticate(@tokens[:access_token])
    end

    users(:mariano).update!(email: "otra@example.com")
    assert_nil OAuth::Token.authenticate(@tokens[:access_token])
  end

  test "a refresh token gives a new pair once, and the old pair goes" do
    fresh = OAuth::Token.refresh(@tokens[:refresh_token], client: @client)

    assert_not_equal @tokens[:access_token], fresh[:access_token]
    assert OAuth::Token.authenticate(fresh[:access_token])
    assert_nil OAuth::Token.authenticate(@tokens[:access_token])
    assert_nil OAuth::Token.refresh(@tokens[:refresh_token], client: @client)
    assert OAuth::Token.refresh(fresh[:refresh_token], client: @client)
  end

  test "a refresh token is the client's, and lasts 90 days" do
    assert_nil OAuth::Token.refresh(@tokens[:refresh_token], client: oauth_clients(:claude_web))

    travel 91.days do
      assert_nil OAuth::Token.refresh(@tokens[:refresh_token], client: @client)
    end
  end
end
