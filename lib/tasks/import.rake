namespace :import do
  desc "Load the organizations in a seed folder: bin/rails \"import:organizations[/path/to/seed]\""
  task :organizations, [ :folder ] => :environment do |_task, args|
    abort "Give the folder: bin/rails \"import:organizations[/path/to/seed]\"" if args[:folder].blank?

    puts Organization::Import.new(args[:folder]).run
  end
end
