# Loads the real organizations from the seed folder outside the repo (never committed), when it's there.
folder = File.expand_path(ENV.fetch("ORGNOTES_SEED_DIR", "~/Projects/personal/orgnotes-data/seed"))

if Dir.exist?(folder)
  puts Organization::Import.new(folder).run
else
  puts "No seed folder at #{folder}, so nothing was loaded."
end
