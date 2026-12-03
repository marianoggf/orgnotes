# Where an MCP client learns how to get in (RFC 9728): the MCP endpoint is the resource, and this app is the server
# that authorizes it. Its address comes from the request, so it's right locally and once the app is online.
class OAuth::ProtectedResourcesController < ActionController::API
  def show
    render json: {
      resource: mcp_url, authorization_servers: [ request.base_url ], scopes_supported: [ OAuth::SCOPE ],
      bearer_methods_supported: %w[ header ], resource_name: "Affari Ferrari"
    }
  end
end
