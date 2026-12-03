# Google is the only way in. Its client comes from the credentials (google.client_id, google.client_secret);
# until they're there, the sign-in page says so. Development also gets OmniAuth's developer strategy, for the
# allowed emails only, so the app can be used locally without a Google client.
#
# The same Google client, named google_drive, asks a signed-in user for leave to save the backup in their Drive
# (decision 91): drive.file only, offline so Google hands back a refresh token, and always on the consent page, so it
# hands one back every time. It comes back to DriveBackupsController.
google = Rails.application.credentials.google || {}
Rails.application.config.x.google_sign_in = google[:client_id].present? && google[:client_secret].present?

Rails.application.config.middleware.use OmniAuth::Builder do
  provider :google_oauth2, google[:client_id], google[:client_secret], scope: "email,profile", prompt: "select_account"
  provider :google_oauth2, google[:client_id], google[:client_secret], name: "google_drive", scope: "email,drive.file",
    access_type: "offline", prompt: "consent", include_granted_scopes: true, overridable_authorize_options: %i[ login_hint ]
  provider :developer if Rails.env.development?
end

OmniAuth.config.logger = Rails.logger
