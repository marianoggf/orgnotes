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

  test "the latest is the last one made, and there's none before the first" do
    assert_nil Backup.latest

    Backup.create(at: 2.days.ago)
    second = Backup.create(at: 1.day.ago)

    assert_equal second.path, Backup.latest.path
  end

  test "archives into one .tar file with its dump and its files" do
    backup = Backup.create(at: Time.zone.local(2026, 11, 27, 3))

    archive = backup.archive(@folder.join("backup.tar"))

    listing = IO.popen([ "tar", "-tf", archive.to_s ], &:read).lines(chomp: true)
    assert_includes listing, "./database.dump"
    assert_includes listing, "./storage/#{@blob.key[0, 2]}/#{@blob.key[2, 2]}/#{@blob.key}"
  end

  test "the job makes one, and without R2 set up it stays on the server" do
    assert_not Backup::Offsite.new.configured?
    assert_difference -> { Backup.all.size } do
      BackupJob.perform_now
    end
  end

  test "the job sends it to R2 when it's set up" do
    target = Pathname(Dir.mktmpdir("offsite"))
    offsite = Backup::Offsite.new(target: target.to_s, password: "a password", salt: "a salt")
    Backup::Offsite.define_singleton_method(:new) { |**| offsite }

    BackupJob.perform_now

    assert_equal [ Backup.all.last.basename.to_s ], offsite.dumps("daily")
  ensure
    Backup::Offsite.singleton_class.remove_method(:new)
    target.rmtree
  end

  test "a night that fails files a Bug in Linear and still fails the job" do
    filed = nil
    linear = Linear.new
    linear.define_singleton_method(:configured?) { true }
    linear.define_singleton_method(:file) { |**issue| filed = issue; "https://linear.app/marianoggf/issue/MAR-99" }
    Linear.define_singleton_method(:new) { linear }
    unreachable = Backup::Offsite.new(target: "/nonexistent/offsite", password: "a password", salt: "a salt")
    Backup::Offsite.define_singleton_method(:new) { |**| unreachable }

    assert_raises(Backup::Offsite::Failed) { BackupJob.perform_now }

    assert_equal "Bug", filed[:type]
    assert_nil filed[:user]
    assert_equal Rails.configuration.x.feedback_linear[:infra_label_id], filed[:area_label_id]
    assert_match "Falló la copia de seguridad", filed[:title]
    assert_match "Backup::Offsite::Failed: rclone copy", filed[:description]
  ensure
    Linear.singleton_class.remove_method(:new)
    Backup::Offsite.singleton_class.remove_method(:new)
  end
end
