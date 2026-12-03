require "open3"

# The copy of the nightly backup that lives off the server, in a private Cloudflare R2 bucket (decision 90). rclone
# sends it, encrypted before it leaves with the passwords in the credentials (backup.password, backup.salt), so R2
# only ever holds noise, names included.
#
# The uploaded files go to files/ and are never removed there, since a stored file never changes. The database goes
# as one dump a night to daily/, the last KEEP_DAILY kept, and the first of each month also to monthly/, the last
# KEEP_MONTHLY kept. A dump and files/ are all a restore needs (docs/qa/restore.md).
class Backup::Offsite
  KEEP_DAILY = Backup::KEEP
  KEEP_MONTHLY = 12

  class Failed < StandardError; end

  # target is where the encrypted copy goes: the R2 bucket, or a folder in the tests.
  def initialize(target: ("r2:#{r2[:bucket]}" if r2[:bucket].present?), password: secrets[:password], salt: secrets[:salt])
    @target, @password, @salt = target, password, salt
  end

  # Without the bucket and the passwords in the credentials, nothing leaves the server.
  def configured?
    [ @target, @password, @salt ].all?(&:present?)
  end

  def upload(backup)
    name = backup.path.basename.to_s
    dump = backup.path.join("database.dump")

    rclone "copy", backup.path.join("storage"), "offsite:files" if backup.path.join("storage").exist?
    rclone "copyto", dump, "offsite:daily/#{name}.dump"
    rclone "copyto", dump, "offsite:monthly/#{name}.dump" if dumps("monthly").none? { |kept| kept.start_with?(name[0, 7]) }
    prune "daily", KEEP_DAILY
    prune "monthly", KEEP_MONTHLY
  end

  # Brings a backup back from R2, decrypted, into folder: its dump as database.dump and every file under storage/.
  # The latest night's unless a name is given, from daily/ or monthly/.
  def download(folder, name: dumps("daily").last)
    raise Failed, "there's no backup in R2 yet" unless name

    from = dumps("daily").include?(name) ? "daily" : "monthly"
    rclone "copyto", "offsite:#{from}/#{name}.dump", Pathname(folder).join("database.dump")
    rclone "copy", "offsite:files", Pathname(folder).join("storage")
  end

  # The dumps kept in daily/ or monthly/, oldest first, as their backup's name ("2026-12-03-030000").
  def dumps(folder)
    listing, status = Open3.capture2(env, "rclone", "lsf", "--recursive", "--files-only", "--exclude", "/files/**", "offsite:")
    raise Failed, "rclone lsf failed" unless status.success?

    listing.lines(chomp: true).filter_map { |line| line.delete_prefix("#{folder}/").delete_suffix(".dump") if line.start_with?("#{folder}/") }.sort
  end

  private
    def prune(folder, keep)
      dumps(folder).reverse.drop(keep).each { |name| rclone "deletefile", "offsite:#{folder}/#{name}.dump" }
    end

    def rclone(*arguments)
      system(env, "rclone", *arguments.map(&:to_s)) or raise Failed, "rclone #{arguments.first} failed"
    end

    def env
      @env ||= {
        "RCLONE_CONFIG" => "",
        "RCLONE_CONFIG_OFFSITE_TYPE" => "crypt",
        "RCLONE_CONFIG_OFFSITE_REMOTE" => @target,
        "RCLONE_CONFIG_OFFSITE_PASSWORD" => obscure(@password),
        "RCLONE_CONFIG_OFFSITE_PASSWORD2" => obscure(@salt),
        "RCLONE_CONFIG_R2_TYPE" => "s3",
        "RCLONE_CONFIG_R2_PROVIDER" => "Cloudflare",
        "RCLONE_CONFIG_R2_ACCESS_KEY_ID" => r2[:access_key_id],
        "RCLONE_CONFIG_R2_SECRET_ACCESS_KEY" => r2[:secret_access_key],
        "RCLONE_CONFIG_R2_ENDPOINT" => ("https://#{r2[:account_id]}.r2.cloudflarestorage.com" if r2[:account_id]),
        "RCLONE_CONFIG_R2_NO_CHECK_BUCKET" => "true"
      }.compact
    end

    # rclone takes its passwords obscured; reading them from stdin keeps them out of the process list.
    def obscure(secret)
      obscured, status = Open3.capture2("rclone", "obscure", "-", stdin_data: secret.to_s)
      raise Failed, "rclone obscure failed" unless status.success?

      obscured.chomp
    end

    def r2
      Rails.application.credentials.r2 || {}
    end

    def secrets
      Rails.application.credentials.backup || {}
    end
end
