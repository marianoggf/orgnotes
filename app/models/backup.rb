# A backup: a pg_dump of the database and a copy of the uploaded files, in a folder of its own named by the time it
# was made, under config.x.backup_folder. Only the last KEEP are kept.
#
# Uploaded files never change once stored, so a file the previous backup already has is hard-linked to it instead
# of copied again: each backup is complete on its own, and thirty of them don't take thirty times the space.
class Backup
  KEEP = 30

  class Failed < StandardError; end

  attr_reader :path

  def self.folder
    Pathname(Rails.configuration.x.backup_folder)
  end

  def self.all
    folder.exist? ? folder.children.select(&:directory?).sort : []
  end

  # The last one made, or nil before the first.
  def self.latest
    all.last&.then { |path| new(path) }
  end

  def self.create(at: Time.current)
    new(folder.join(at.strftime("%Y-%m-%d-%H%M%S"))).tap(&:create)
  end

  def initialize(path)
    @path = path
  end

  def create
    previous = Backup.all.last
    path.mkpath
    dump_database
    copy_storage(previous&.join("storage"))
    prune
  end

  # The whole backup as one .tar file at file, for where a folder can't go: a user's Google Drive (decision 91).
  def archive(file)
    system("tar", "-cf", file.to_s, "-C", path.to_s, ".") or raise Failed, "tar failed for #{path}"
    Pathname(file)
  end

  private
    def dump_database
      config = ActiveRecord::Base.connection_db_config.configuration_hash
      env = { "PGHOST" => config[:host], "PGPORT" => config[:port]&.to_s, "PGUSER" => config[:username], "PGPASSWORD" => config[:password] }.compact
      dumped = system(env, "pg_dump", "--format=custom", "--no-owner", "--file=#{path.join("database.dump")}", config.fetch(:database))
      raise Failed, "pg_dump failed for #{config[:database]}" unless dumped
    end

    def copy_storage(previous)
      storage = Pathname(ActiveStorage::Blob.service.root)
      return unless storage.exist?

      Pathname.glob(storage.join("**/*")).select(&:file?).each do |file|
        relative = file.relative_path_from(storage)
        target = path.join("storage", relative)
        target.dirname.mkpath
        earlier = previous&.join(relative)
        earlier&.file? ? FileUtils.ln(earlier, target) : FileUtils.cp(file, target, preserve: true)
      end
    end

    def prune
      Backup.all.reverse.drop(KEEP).each(&:rmtree)
    end
end
