# Where a client trades the consent page's code, or a refresh token, for tokens (RFC 6749, 3.2). An API endpoint, with
# no session and so no CSRF token: the client authenticates itself when it has a secret, and PKCE ties the code to
# whoever asked for it.
class OAuth::TokensController < ActionController::API
  rate_limit to: 30, within: 1.minute

  def create
    response.headers["Cache-Control"] = "no-store"
    client = OAuth::Client.authenticate(*client_credentials) or return refuse(:invalid_client, status: :unauthorized)

    tokens =
      case params[:grant_type]
      when "authorization_code"
        user = OAuth::Code.redeem(params[:code], client: client, redirect_uri: params[:redirect_uri], verifier: params[:code_verifier])
        OAuth::Token.issue(client: client, user: user) if user
      when "refresh_token"
        OAuth::Token.refresh(params[:refresh_token], client: client)
      else
        return refuse(:unsupported_grant_type)
      end
    tokens ? render(json: tokens) : refuse(:invalid_grant)
  end

  private
    # From the Authorization header (client_secret_basic), or else the form (client_secret_post, or none).
    def client_credentials
      if ActionController::HttpAuthentication::Basic.has_basic_credentials?(request)
        ActionController::HttpAuthentication::Basic.user_name_and_password(request)
      else
        [ params[:client_id], params[:client_secret] ]
      end
    end

    def refuse(error, status: :bad_request)
      render json: { error: error }, status: status
    end
end
