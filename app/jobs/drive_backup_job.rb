# Once a week (config/recurring.yml), the latest nightly backup goes to the Google Drive of everyone who turned it on
# (decision 91). Before the first backup there's nothing to send.
class DriveBackupJob < ApplicationJob
  def perform
    backup = Backup.latest
    DriveBackup.upload_all(backup) if backup
  end
end
