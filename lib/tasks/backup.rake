namespace :backup do
  desc "Bring a backup back from R2 into a folder, to restore it (docs/qa/restore.md): bin/rails \"backup:download[/path/to/folder]\", or [folder,2026-12-01-030000] for an earlier one"
  task :download, [ :folder, :name ] => :environment do |_task, args|
    abort "Give the folder: bin/rails \"backup:download[/path/to/folder]\"" if args[:folder].blank?

    offsite = Backup::Offsite.new
    abort "R2 isn't set up in the credentials" unless offsite.configured?

    offsite.download(args[:folder], **{ name: args[:name] }.compact)
    puts "Downloaded into #{args[:folder]}: database.dump and storage/"
  end
end
