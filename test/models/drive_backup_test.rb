require "test_helper"

class DriveBackupTest < ActiveSupport::TestCase
  UPLOAD_ADDRESS = "https://www.googleapis.com/upload/drive/v3/files?uploadType=resumable&upload_id=xyz"

  setup do
    @folder = Pathname(Dir.mktmpdir("backups"))
    @was = Rails.configuration.x.backup_folder
    Rails.configuration.x.backup_folder = @folder.to_s
  end

  teardown do
    Rails.configuration.x.backup_folder = @was
    @folder.rmtree
  end

  test "turning it on keeps Google's refresh token, encrypted" do
    assert DriveBackup.turn_on(users(:ana), credentials)

    drive_backup = users(:ana).reload.drive_backup
    assert_equal "1//refresh-token", drive_backup.refresh_token
    assert drive_backup.encrypted_attribute?(:refresh_token)
    assert_not_includes drive_backup.ciphertext_for(:refresh_token), "refresh-token"
  end

  test "it isn't turned on when the Drive was unticked on Google's page, or Google sent no token" do
    assert_not DriveBackup.turn_on(users(:ana), credentials(scope: "email openid"))
    assert_not DriveBackup.turn_on(users(:ana), credentials(refresh_token: nil))
    assert_not DriveBackup.turn_on(users(:ana), nil)

    assert_nil users(:ana).reload.drive_backup
  end

  test "turning it on again takes the new token and forgets a failed week, keeping the copy to replace" do
    drive_backup = users(:ana).create_drive_backup!(refresh_token: "old", file_id: "file-1", failed_at: 1.day.ago)

    assert DriveBackup.turn_on(users(:ana), credentials)

    drive_backup.reload
    assert_equal "1//refresh-token", drive_backup.refresh_token
    assert_equal "file-1", drive_backup.file_id
    assert_not drive_backup.failed?
  end

  test "an upload gets a fresh access token, sends the archive in a resumable upload and deletes the previous one" do
    drive_backup = users(:ana).create_drive_backup!(refresh_token: "1//refresh-token", file_id: "file-1")
    archive = archive_with("the backup")

    travel_to Time.zone.local(2026, 12, 6, 4) do
      with_google_answering(*uploaded("file-2"), [ 204, "" ]) do |google|
        drive_backup.upload(archive)

        token, start, put, delete = google.requests
        assert_equal "https://oauth2.googleapis.com/token", token.uri.to_s
        assert_equal({ "grant_type" => "refresh_token", "refresh_token" => "1//refresh-token" },
          URI.decode_www_form(token.body).to_h.slice("grant_type", "refresh_token"))

        assert_equal "https://www.googleapis.com/upload/drive/v3/files?uploadType=resumable", start.uri.to_s
        assert_equal "Bearer ya29.access", start["authorization"]
        assert_equal "Affari Ferrari, copia de seguridad del 2026-12-06.tar", JSON.parse(start.body)["name"]
        assert_equal archive.size.to_s, start["x-upload-content-length"]

        assert_equal [ "PUT", UPLOAD_ADDRESS ], [ put.method, put.uri.to_s ]
        assert_equal "the backup", google.uploaded

        assert_equal [ "DELETE", "https://www.googleapis.com/drive/v3/files/file-1" ], [ delete.method, delete.uri.to_s ]
      end
    end

    drive_backup.reload
    assert_equal "file-2", drive_backup.file_id
    assert_equal Time.zone.local(2026, 12, 6, 4), drive_backup.uploaded_at
    assert_not drive_backup.failed?
  end

  test "the first upload has nothing to delete, and a previous one already gone from the Drive is fine" do
    drive_backup = users(:ana).create_drive_backup!(refresh_token: "1//refresh-token")

    with_google_answering(*uploaded("file-1")) { drive_backup.upload(archive_with("first")) }
    with_google_answering(*uploaded("file-2"), [ 404, "" ]) { drive_backup.upload(archive_with("second")) }

    assert_equal "file-2", drive_backup.reload.file_id
    assert_not drive_backup.failed?
  end

  test "a week that doesn't arrive, as when the permission was taken away, is only marked as failed" do
    drive_backup = users(:ana).create_drive_backup!(refresh_token: "1//refresh-token", file_id: "file-1", uploaded_at: 1.week.ago)

    with_google_answering([ 400, { error: "invalid_grant" }.to_json ]) do
      assert_nothing_raised { drive_backup.upload(archive_with("the backup")) }
    end

    drive_backup.reload
    assert drive_backup.failed?
    assert_equal "file-1", drive_backup.file_id, "the copy already there stays"
  end

  test "a full Drive, or a connection that breaks, fails the week too" do
    drive_backup = users(:ana).create_drive_backup!(refresh_token: "1//refresh-token")

    with_google_answering(*uploaded("unused")[0, 2], [ 403, { error: { reason: "storageQuotaExceeded" } }.to_json ]) do
      drive_backup.upload(archive_with("the backup"))
    end
    assert drive_backup.reload.failed?

    drive_backup.update!(failed_at: nil)
    with_google_answering([ Net::ReadTimeout.new ]) { drive_backup.upload(archive_with("the backup")) }
    assert drive_backup.reload.failed?
  end

  test "the job sends the latest backup, archived once, to every Drive turned on, one failing not stopping the others" do
    @folder.join("2026-12-05-030000").mkpath
    latest = @folder.join("2026-12-06-030000").tap(&:mkpath)
    latest.join("database.dump").write("PGDMP latest")
    ana = users(:ana).create_drive_backup!(refresh_token: "ana")
    mariano = users(:mariano).create_drive_backup!(refresh_token: "mariano")

    with_google_answering([ 400, { error: "invalid_grant" }.to_json ], *uploaded("file-1")) do |google|
      DriveBackupJob.perform_now

      assert_includes google.uploaded, "PGDMP latest"
    end

    assert_equal 1, [ ana, mariano ].map(&:reload).count(&:failed?)
    assert_equal 1, [ ana, mariano ].count { |drive_backup| drive_backup.file_id == "file-1" }
  end

  test "the job sends nothing before the first backup, or when nobody turned it on" do
    users(:ana).create_drive_backup!(refresh_token: "ana")
    DriveBackupJob.perform_now
    assert_nil users(:ana).drive_backup.reload.failed_at, "Google was never called"

    users(:ana).drive_backup.delete
    @folder.join("2026-12-06-030000").mkpath
    assert_nothing_raised { DriveBackupJob.perform_now }
  end

  test "turning it off takes the token back from Google and forgets it" do
    drive_backup = users(:ana).create_drive_backup!(refresh_token: "1//refresh-token")

    with_google_answering([ 200, "" ]) do |google|
      drive_backup.destroy

      assert_equal "https://oauth2.googleapis.com/revoke", google.requests.first.uri.to_s
      assert_equal "token=1%2F%2Frefresh-token", google.requests.first.body
    end
    assert_nil users(:ana).reload.drive_backup
  end

  test "it's turned off even when Google won't take the token back" do
    users(:ana).create_drive_backup!(refresh_token: "1//refresh-token")

    with_google_answering([ 400, { error: "invalid_token" }.to_json ]) { users(:ana).drive_backup.destroy }

    assert_nil users(:ana).reload.drive_backup
  end

  test "a user who goes takes it with them" do
    users(:ana).create_drive_backup!(refresh_token: "1//refresh-token")

    with_google_answering([ 200, "" ]) do
      assert_difference -> { DriveBackup.count }, -1 do
        users(:ana).destroy
      end
    end
  end

  private
    def credentials(scope: "email openid #{DriveBackup::SCOPE}", refresh_token: "1//refresh-token")
      OmniAuth::AuthHash.new(token: "ya29.access", refresh_token: refresh_token, scope: scope)
    end

    def archive_with(content)
      @folder.join("archive-#{SecureRandom.hex(4)}.tar").tap { |file| file.write(content) }
    end

    # Google's answers to a token refresh, the start of an upload and its file, which Google calls id.
    def uploaded(id)
      [ [ 200, { access_token: "ya29.access", expires_in: 3599 }.to_json ],
        [ 200, "", { "location" => UPLOAD_ADDRESS } ],
        [ 200, { id: id }.to_json ] ]
    end
end
