# Google is the only way in. Its client comes from the credentials (google.client_id, google.client_secret);
# until they're there, the sign-in page says so. Development also gets OmniAuth's developer strategy, for the
# allowed emails only, so the app can be used locally without a Google client.
google = Rails.application.credentials.google || {}
Rails.application.config.x.google_sign_in = google[:client_id].present? && google[:client_secret].present?

Rails.application.config.middleware.use OmniAuth::Builder do
  provider :google_oauth2, google[:client_id], google[:client_secret], scope: "email,profile", prompt: "select_account"
  provider :developer if Rails.env.development?
end

OmniAuth.config.logger = Rails.logger
