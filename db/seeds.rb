# The kinds of card, with their colour and icon, General first: a new card starts as the first one (decision 47).
[
  [ "General", "#6b6b66", "info" ], [ "Novedades", "#b7791f", "news" ], [ "Decisiones", "#b83280", "decision" ],
  [ "Trámites", "#2c7a7b", "stamp" ], [ "Finanzas", "#2f855a", "money" ], [ "Propiedades", "#9c5b2e", "house" ]
].each { |name, color, icon| Kind.find_or_create_by!(name: name) { |kind| kind.assign_attributes(color: color, icon: icon) } }

# The real organizations, from the seed folder outside the repo (never committed), when it's there.
folder = File.expand_path(ENV.fetch("ORGNOTES_SEED_DIR", "~/Projects/personal/orgnotes-data/seed"))

if Dir.exist?(folder)
  puts Organization::Import.new(folder).run
else
  puts "No seed folder at #{folder}, so nothing was loaded."
end
