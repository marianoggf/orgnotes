# The nightly backup (config/recurring.yml).
class BackupJob < ApplicationJob
  def perform
    Backup.create
  end
end
