require "test_helper"

class Backup::OffsiteTest < ActiveSupport::TestCase
  setup do
    @folder = Pathname(Dir.mktmpdir("backups"))
    @target = Pathname(Dir.mktmpdir("offsite"))
    @was = Rails.configuration.x.backup_folder
    Rails.configuration.x.backup_folder = @folder.to_s
    @blob = ActiveStorage::Blob.create_and_upload!(io: file_fixture("photo.jpg").open, filename: "photo.jpg")
    @offsite = Backup::Offsite.new(target: @target.to_s, password: "a password", salt: "a salt")
  end

  teardown do
    Rails.configuration.x.backup_folder = @was
    @folder.rmtree
    @target.rmtree
  end

  test "sends the dump and the files encrypted, and reads them back with the passwords" do
    backup = Backup.create(at: Time.zone.local(2026, 12, 3, 3))

    @offsite.upload(backup)

    stored = @target.glob("**/*").select(&:file?)
    assert_equal files_in(backup) + 2, stored.size, "the files, the daily dump and the month's dump"
    assert stored.none? { |file| file.to_s.include?("daily") || file.to_s.include?(@blob.key) }, "names are encrypted"
    assert stored.none? { |file| file.binread.include?("PGDMP") }, "contents are encrypted"

    assert_equal [ "2026-12-03-030000" ], @offsite.dumps("daily")
    assert_equal [ "2026-12-03-030000" ], @offsite.dumps("monthly")
    photo = read_back("files/#{@blob.key[0, 2]}/#{@blob.key[2, 2]}/#{@blob.key}")
    assert_equal file_fixture("photo.jpg").binread, photo
  end

  test "a file already sent isn't sent again, and only the first backup of a month goes to monthly" do
    @offsite.upload(Backup.create(at: Time.zone.local(2026, 12, 3, 3)))
    second = Backup.create(at: Time.zone.local(2026, 12, 4, 3))
    @offsite.upload(second)

    assert_equal %w[ 2026-12-03-030000 2026-12-04-030000 ], @offsite.dumps("daily")
    assert_equal %w[ 2026-12-03-030000 ], @offsite.dumps("monthly")
    assert_equal files_in(second) + 3, @target.glob("**/*").count(&:file?), "the files once, and three dumps"
  end

  test "keeps the last thirty nights and the last twelve months" do
    earlier = Pathname(Dir.mktmpdir("earlier"))
    (1..30).each { |day| earlier.join("daily").tap(&:mkpath).join("2026-01-%02d-030000.dump" % day).write("dump") }
    (1..12).each { |month| earlier.join("monthly").tap(&:mkpath).join("2025-%02d-01-030000.dump" % month).write("dump") }
    assert system(@offsite.send(:env), "rclone", "copy", earlier.to_s, "offsite:")

    @offsite.upload(Backup.create(at: Time.zone.local(2026, 1, 31, 3)))

    assert_equal Backup::Offsite::KEEP_DAILY, @offsite.dumps("daily").size
    assert_equal %w[ 2026-01-02-030000 2026-01-31-030000 ], @offsite.dumps("daily").values_at(0, -1)
    assert_equal Backup::Offsite::KEEP_MONTHLY, @offsite.dumps("monthly").size
    assert_equal %w[ 2025-02-01-030000 2026-01-31-030000 ], @offsite.dumps("monthly").values_at(0, -1)
  ensure
    earlier&.rmtree
  end

  test "brings a backup back, decrypted, the latest night's or the one named" do
    first = Backup.create(at: Time.zone.local(2026, 11, 30, 3))
    @offsite.upload(first)
    last = Backup.create(at: Time.zone.local(2026, 12, 3, 3))
    @offsite.upload(last)
    restored = Pathname(Dir.mktmpdir("restored"))

    @offsite.download(restored)
    assert_equal last.path.join("database.dump").binread, restored.join("database.dump").binread
    assert_equal files_in(last), restored.join("storage").glob("**/*").count(&:file?)

    @offsite.download(restored, name: "2026-11-30-030000")
    assert_equal first.path.join("database.dump").binread, restored.join("database.dump").binread
  ensure
    restored&.rmtree
  end

  test "with the wrong password nothing can be read" do
    @offsite.upload(Backup.create(at: Time.zone.local(2026, 12, 3, 3)))

    stranger = Backup::Offsite.new(target: @target.to_s, password: "another", salt: "a salt")
    assert_empty stranger.dumps("daily")
  end

  test "a failed upload raises" do
    @target.chmod(0o500)

    assert_raises(Backup::Offsite::Failed) { @offsite.upload(Backup.create(at: Time.zone.local(2026, 12, 3, 3))) }
  ensure
    @target.chmod(0o700)
  end

  private
    def files_in(backup)
      backup.path.join("storage").glob("**/*").count(&:file?)
    end

    def read_back(path)
      env = @offsite.send(:env)
      output, status = Open3.capture2(env, "rclone", "cat", "offsite:#{path}", binmode: true)
      assert status.success?
      output
    end
end
