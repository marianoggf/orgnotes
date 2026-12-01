# What the authorization server offers and where (RFC 8414): registration, the consent page, the token endpoint.
class OAuth::AuthorizationServersController < ActionController::API
  def show
    render json: {
      issuer: request.base_url, authorization_endpoint: new_oauth_authorization_url, token_endpoint: oauth_token_url,
      registration_endpoint: oauth_clients_url, scopes_supported: [ OAuth::SCOPE ], response_types_supported: %w[ code ],
      grant_types_supported: OAuth::Client::GRANT_TYPES, code_challenge_methods_supported: %w[ S256 ],
      token_endpoint_auth_methods_supported: OAuth::Client::AUTH_METHODS
    }
  end
end
