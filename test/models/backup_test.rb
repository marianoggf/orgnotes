require "test_helper"

class BackupTest < ActiveSupport::TestCase
  setup do
    @folder = Pathname(Dir.mktmpdir("backups"))
    @was = Rails.configuration.x.backup_folder
    Rails.configuration.x.backup_folder = @folder.to_s
    @blob = ActiveStorage::Blob.create_and_upload!(io: file_fixture("photo.jpg").open, filename: "photo.jpg")
  end

  teardown do
    Rails.configuration.x.backup_folder = @was
    @folder.rmtree
  end

  test "dumps the database and copies the uploaded files" do
    backup = Backup.create(at: Time.zone.local(2026, 11, 27, 3))

    assert_equal @folder.join("2026-11-27-030000"), backup.path
    assert backup.path.join("database.dump").read(5).start_with?("PGDMP")
    copy = backup.path.join("storage", @blob.key[0, 2], @blob.key[2, 2], @blob.key)
    assert_equal file_fixture("photo.jpg").binread, copy.binread
  end

  test "a file the previous backup has is linked, not copied again" do
    first = Backup.create(at: 2.days.ago)
    second = Backup.create(at: 1.day.ago)

    relative = Pathname("storage").join(@blob.key[0, 2], @blob.key[2, 2], @blob.key)
    assert_equal first.path.join(relative).stat.ino, second.path.join(relative).stat.ino
  end

  test "keeps the last thirty" do
    31.times { |day| @folder.join("2026-10-%02d-030000" % (day + 1)).mkpath }

    Backup.create(at: Time.zone.local(2026, 11, 27, 3))

    assert_equal Backup::KEEP, Backup.all.size
    assert_equal "2026-10-03-030000", Backup.all.first.basename.to_s
    assert_equal "2026-11-27-030000", Backup.all.last.basename.to_s
  end

  test "the job makes one" do
    assert_difference -> { Backup.all.size } do
      BackupJob.perform_now
    end
  end
end
