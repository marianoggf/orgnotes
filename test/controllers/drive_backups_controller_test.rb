require "test_helper"

class DriveBackupsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:ana) }
  teardown { OmniAuth.config.mock_auth.delete(:google_drive) }

  test "settings offer the weekly copy in your Drive, with Activar going to Google for your own account" do
    get settings_url

    assert_select ".drive-backup .me-name", I18n.t("settings.drive_backup.title")
    assert_select ".drive-backup p", I18n.t("settings.drive_backup.offer")
    assert_select ".drive-backup form[action='/auth/google_drive'][method=post]" do
      assert_select "input[name=login_hint][value='ana@example.com']"
      assert_select "button[data-turbo=false]", /Activar/
    end
  end

  test "Google coming back with leave for the Drive turns it on" do
    google_answers(scope: "email openid #{DriveBackup::SCOPE}")

    get drive_backup_callback_url

    assert_redirected_to settings_url
    assert_equal "1//refresh-token", users(:ana).reload.drive_backup.refresh_token
    follow_redirect!
    assert_select ".toast", I18n.t("drive_backups.create.turned_on")
    assert_select ".drive-backup p", I18n.t("settings.drive_backup.active")
    assert_select ".drive-backup .drive-backup-status", I18n.t("settings.drive_backup.first")
    assert_select ".drive-backup form[action='#{drive_backup_path}'] input[name=_method][value=delete]"
  end

  test "without leave for the Drive it stays off, and settings say why" do
    google_answers(scope: "email openid")

    get drive_backup_callback_url

    assert_nil users(:ana).reload.drive_backup
    follow_redirect!
    assert_select ".drive-backup .drive-backup-status.failed", I18n.t("drive_backups.create.no_permission")
  end

  test "saying no on Google's page goes back to settings" do
    OmniAuth.config.mock_auth[:google_drive] = :access_denied

    get drive_backup_callback_url
    follow_redirect!

    assert_redirected_to "/settings"
    assert_nil users(:ana).reload.drive_backup
  end

  test "settings say when the last copy arrived, or that it didn't" do
    drive_backup = users(:ana).create_drive_backup!(refresh_token: "1//refresh-token", uploaded_at: Time.zone.local(2026, 11, 29, 4))

    get settings_url
    assert_select ".drive-backup .drive-backup-status", I18n.t("settings.drive_backup.uploaded", date: "29 nov 2026")

    drive_backup.update!(failed_at: Time.zone.local(2026, 12, 6, 4))
    get settings_url
    assert_select ".drive-backup .drive-backup-status.failed", I18n.t("settings.drive_backup.failed", date: "6 dic 2026")
  end

  test "Desactivar turns it off, taking the token back from Google" do
    users(:ana).create_drive_backup!(refresh_token: "1//refresh-token")

    with_google_answering([ 200, "" ]) do |google|
      delete drive_backup_url

      assert_equal "https://oauth2.googleapis.com/revoke", google.requests.sole.uri.to_s
    end

    assert_redirected_to settings_url
    assert_nil users(:ana).reload.drive_backup
    follow_redirect!
    assert_select ".toast", I18n.t("drive_backups.destroy.turned_off")
  end

  test "only someone signed in turns it on" do
    delete session_url
    google_answers(scope: "email openid #{DriveBackup::SCOPE}")

    get drive_backup_callback_url

    assert_redirected_to new_session_url
    assert_equal 0, DriveBackup.count
  end

  private
    def google_answers(scope:)
      OmniAuth.config.mock_auth[:google_drive] = OmniAuth::AuthHash.new(
        provider: "google_drive", uid: "1234", info: { email: "ana@example.com" },
        credentials: { token: "ya29.access", refresh_token: "1//refresh-token", scope: scope }
      )
    end
end
