# A client asking, through the user's browser, to connect in their name (RFC 6749, 4.1, with PKCE S256): what the
# consent page shows, and where Permitir or Cancelar sends the user back to.
class OAuth::Authorization
  PARAMS = %i[ client_id redirect_uri response_type code_challenge code_challenge_method state scope resource ].freeze

  def initialize(params)
    @params = params.to_h.symbolize_keys.slice(*PARAMS).transform_values(&:to_s)
  end

  def client
    @client ||= OAuth::Client.find_by(uid: @params[:client_id])
  end

  # What's wrong with it: :unknown_client and :bad_redirect_uri can only be said on the page, since there's nowhere
  # safe to send the user back to; :invalid_request goes back to the client. Nil when it's fine.
  def problem
    if client.nil? then :unknown_client
    elsif !client.redirect_uri?(@params[:redirect_uri]) then :bad_redirect_uri
    elsif @params[:response_type] != "code" || @params[:code_challenge].blank? || @params[:code_challenge_method] != "S256" then :invalid_request
    end
  end

  # What the consent page's buttons send, so Permitir and Cancelar answer this same request.
  def to_params
    @params
  end

  # Permitir: back to the client with a code for the user.
  def allow(user)
    back code: OAuth::Code.issue(client: client, user: user, redirect_uri: @params[:redirect_uri], code_challenge: @params[:code_challenge])
  end

  # Cancelar.
  def deny
    back error: "access_denied"
  end

  # A request without PKCE S256 or that isn't for a code.
  def refusal
    back error: "invalid_request", error_description: "A code with PKCE S256 is required."
  end

  private
    def back(**query)
      uri = URI.parse(@params[:redirect_uri])
      uri.query = [ uri.query, query.merge(state: @params[:state].presence).compact.to_query ].compact_blank.join("&")
      uri.to_s
    end
end
