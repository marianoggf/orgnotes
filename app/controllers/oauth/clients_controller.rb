# Dynamic client registration (RFC 7591): Claude registers itself the first time it connects. An API endpoint, with no
# session and so no CSRF token; what a client gets from registering is only the right to ask the user.
class OAuth::ClientsController < ActionController::API
  rate_limit to: 10, within: 1.minute

  def create
    client = OAuth::Client.create!(name: params[:client_name].to_s, redirect_uris: Array(params[:redirect_uris]).grep(String),
      token_endpoint_auth_method: params[:token_endpoint_auth_method].presence || "client_secret_basic")
    render json: client.registration, status: :created
  rescue ActiveRecord::RecordInvalid => invalid
    error = invalid.record.errors.include?(:redirect_uris) ? "invalid_redirect_uri" : "invalid_client_metadata"
    render json: { error: error, error_description: invalid.record.errors.full_messages.to_sentence }, status: :bad_request
  end
end
