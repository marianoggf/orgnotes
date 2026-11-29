# The MCP endpoint (Streamable HTTP, answered as plain JSON, decision 54): Claude POSTs its JSON-RPC messages with the
# token the consent page led to, and each one gets its answer at once. Stateless: no session id and no event stream.
# An API endpoint, without cookies and so without a CSRF token; a browser's Origin from anywhere but the app itself is
# turned away, so no web page can reach it through someone's browser.
class MCP::MessagesController < ActionController::API
  # The body is read as JSON-RPC below, not as params.
  wrap_parameters false
  before_action :check_origin, :authenticate

  def create
    server = MCP::Server.new(user: @token.user, base_url: request.base_url)
    message = JSON.parse(request.raw_post)
    replies = message.is_a?(Array) ? message.filter_map { |one| server.reply_to(one) } : server.reply_to(message)
    replies.present? ? render(json: replies) : head(:accepted)
  rescue JSON::ParserError
    render json: MCP::Server::PARSE_ERROR, status: :bad_request
  end

  private
    def check_origin
      head :forbidden if request.origin.present? && request.origin != request.base_url
    end

    # Without a good token, a 401 that says where to find out how to get one (RFC 9728, 5.1).
    def authenticate
      bearer = request.authorization.to_s[/\ABearer (\S+)\z/, 1]
      @token = OAuth::Token.authenticate(bearer) if bearer
      return if @token

      response.headers["WWW-Authenticate"] =
        %(Bearer resource_metadata="#{oauth_protected_resource_url(resource: "mcp")}", scope="#{OAuth::SCOPE}"#{', error="invalid_token"' if bearer})
      render json: { error: "unauthorized" }, status: :unauthorized
    end
end
