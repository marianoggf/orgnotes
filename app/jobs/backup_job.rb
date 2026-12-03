# The nightly backup (config/recurring.yml): made on the server, then copied to R2 when it's set up. A failure files
# a Bug in Linear and still fails the job.
class BackupJob < ApplicationJob
  def perform
    backup = Backup.create
    offsite = Backup::Offsite.new
    offsite.upload(backup) if offsite.configured?
  rescue => error
    Backup::Failure.new(error).report
    raise
  end
end
