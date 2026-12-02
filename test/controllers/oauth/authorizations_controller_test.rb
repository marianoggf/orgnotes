require "test_helper"

class OAuth::AuthorizationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @request_params = {
      client_id: "claude-code-client", redirect_uri: "http://localhost:54321/callback", response_type: "code",
      code_challenge: "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM", code_challenge_method: "S256", state: "abc", scope: "cards"
    }
  end

  test "without a session it goes through the app's sign-in and comes back to the consent page" do
    get new_oauth_authorization_url(@request_params)
    assert_redirected_to new_session_url

    sign_in_as users(:mariano)
    assert_redirected_to new_oauth_authorization_url(@request_params)
  end

  test "the consent page says who is connecting what, with Cancelar and Permitir" do
    sign_in_as users(:mariano)

    get new_oauth_authorization_url(@request_params)

    assert_response :success
    assert_select ".connect h1", "Conectar Claude con Affari Ferrari"
    assert_select ".connect .sign-in-sub", "Entraste como marianoggf@gmail.com"
    assert_select ".connect-can li", 3
    assert_select ".connect-actions form[action='#{oauth_authorization_path}'] input[name=_method][value=delete] + button.btn", "Cancelar"
    assert_select ".connect-actions form[action='#{oauth_authorization_path}'][data-turbo=false] button.btn.primary", "Permitir"
    assert_select ".connect-actions input[name=code_challenge][value='#{@request_params[:code_challenge]}']", 2
  end

  test "Permitir sends the user back to the client with a code and its state" do
    sign_in_as users(:mariano)

    assert_difference "OAuth::Code.count" do
      post oauth_authorization_url, params: @request_params
    end

    location = URI.parse(response.location)
    assert_equal "http://localhost:54321/callback", "#{location.scheme}://#{location.host}:#{location.port}#{location.path}"
    query = Rack::Utils.parse_query(location.query)
    assert_equal "abc", query["state"]
    assert_equal users(:mariano), OAuth::Code.find_by(digest: OAuth.digest(query["code"])).user
  end

  test "Cancelar sends the user back with a no" do
    sign_in_as users(:mariano)

    assert_no_difference "OAuth::Code.count" do
      delete oauth_authorization_url, params: @request_params
    end

    assert_redirected_to "http://localhost:54321/callback?error=access_denied&state=abc"
  end

  test "an unknown client or an address it didn't register only get a page saying it can't connect" do
    sign_in_as users(:mariano)

    get new_oauth_authorization_url(@request_params.merge(client_id: "nadie"))
    assert_response :bad_request
    assert_select ".connect h1", "No se pudo conectar"

    post oauth_authorization_url, params: @request_params.merge(redirect_uri: "http://localhost:9999/otro")
    assert_response :bad_request
    assert_equal 0, OAuth::Code.count
  end

  test "a request without PKCE S256 goes back to the client refused, with no code" do
    sign_in_as users(:mariano)

    post oauth_authorization_url, params: @request_params.merge(code_challenge_method: "plain")

    assert_match %r{\Ahttp://localhost:54321/callback\?error=invalid_request&error_description=.+&state=abc\z}, response.location
    assert_equal 0, OAuth::Code.count
  end
end
