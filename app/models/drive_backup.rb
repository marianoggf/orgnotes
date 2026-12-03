require "net/http"

# A user's own copy of the backup, in their Google Drive (decision 91). They turn it on from Configuración: Google
# asks them for leave to create files in their Drive (drive.file, so the app only ever sees the files it made there),
# and the refresh token it gives back is kept, encrypted, to send the copy while they're away. Once a week
# DriveBackupJob sends the latest nightly backup to every Drive turned on, as one .tar file, and deletes the one sent
# the week before: each Drive holds only the latest. Turning it off revokes the token and forgets it; the copy
# already in their Drive stays theirs.
#
# A week that doesn't arrive (the permission taken away in Google, a full Drive) is only marked, and Configuración
# says so; the next week tries again.
class DriveBackup < ApplicationRecord
  SCOPE = "https://www.googleapis.com/auth/drive.file"
  TOKEN_URL = URI("https://oauth2.googleapis.com/token")
  REVOKE_URL = URI("https://oauth2.googleapis.com/revoke")
  UPLOAD_URL = URI("https://www.googleapis.com/upload/drive/v3/files?uploadType=resumable")
  FILES_URL = "https://www.googleapis.com/drive/v3/files"

  class Failed < StandardError; end

  belongs_to :user
  encrypts :refresh_token

  validates :refresh_token, presence: true

  before_destroy :revoke

  # Turns it on for user with the credentials Google sent back, unless they unticked their Drive on Google's page.
  def self.turn_on(user, credentials)
    return false unless credentials&.scope.to_s.split.include?(SCOPE)

    (user.drive_backup || user.build_drive_backup).update(refresh_token: credentials.refresh_token, failed_at: nil)
  end

  # Sends backup to every Drive turned on, archived once for all of them.
  def self.upload_all(backup)
    return if none?

    Dir.mktmpdir("drive-backup") do |folder|
      archive = backup.archive(Pathname(folder).join("#{backup.path.basename}.tar"))
      find_each { |drive_backup| drive_backup.upload(archive) }
    end
  end

  # Sends the archive and deletes the one sent before. Anything that goes wrong only marks the week as failed, so one
  # Drive never stops the others.
  def upload(archive)
    token = access_token
    previous = file_id
    update!(file_id: send_file(archive, token), uploaded_at: Time.current, failed_at: nil)
    delete_file(previous, token) if previous
  rescue => error
    Rails.logger.warn("Drive backup for user #{user_id} failed: #{error.class}: #{error.message}")
    update!(failed_at: Time.current)
  end

  def failed?
    failed_at.present?
  end

  private
    def access_token
      response = send_to_google(form(Net::HTTP::Post.new(TOKEN_URL), client_id: google[:client_id],
        client_secret: google[:client_secret], refresh_token: refresh_token, grant_type: "refresh_token"))
      JSON.parse(response.body).fetch("access_token")
    end

    # A resumable upload (Drive's way for big files, a backup is about 60 MB): its metadata first, then the file in
    # one go to the address Google gives back.
    def send_file(archive, token)
      start = Net::HTTP::Post.new(UPLOAD_URL, "Authorization" => "Bearer #{token}", "Content-Type" => "application/json; charset=UTF-8",
        "X-Upload-Content-Type" => "application/x-tar", "X-Upload-Content-Length" => archive.size.to_s)
      start.body = { name: I18n.t("drive_backups.file_name", date: Date.current.iso8601), mimeType: "application/x-tar" }.to_json
      location = send_to_google(start)["location"] or raise Failed, "Google gave no upload address"

      archive.open("rb") do |file|
        put = Net::HTTP::Put.new(URI(location), "Content-Type" => "application/x-tar", "Content-Length" => archive.size.to_s)
        put.body_stream = file
        JSON.parse(send_to_google(put).body).fetch("id")
      end
    end

    # Gone already (deleted by hand in their Drive) is as good as deleted. One that can't be deleted stays in their
    # Drive, and the new one has still arrived.
    def delete_file(id, token)
      send_to_google(Net::HTTP::Delete.new(URI("#{FILES_URL}/#{id}"), "Authorization" => "Bearer #{token}"), allow: Net::HTTPNotFound)
    rescue => error
      Rails.logger.warn("Deleting the previous Drive backup of user #{user_id} failed: #{error.class}: #{error.message}")
    end

    # Taking the token back from Google is a courtesy: forgetting it is what turns it off, so a refusal doesn't stop it.
    def revoke
      send_to_google(form(Net::HTTP::Post.new(REVOKE_URL), token: refresh_token))
    rescue => error
      Rails.logger.warn("Revoking the Drive token of user #{user_id} failed: #{error.class}: #{error.message}")
    end

    def form(request, **fields)
      request.tap { request.set_form_data(fields) }
    end

    def send_to_google(request, allow: nil)
      response = http(request)
      return response if response.is_a?(Net::HTTPSuccess) || (allow && response.is_a?(allow))

      raise Failed, "Google answered #{response.code} to #{request.method} #{request.uri.host}#{request.uri.path}: #{response.body.to_s.truncate(200)}"
    end

    def http(request)
      Net::HTTP.start(request.uri.host, request.uri.port, use_ssl: true, open_timeout: 15, read_timeout: 300) do |connection|
        connection.request(request)
      end
    end

    def google
      Rails.application.credentials.google || {}
    end
end
