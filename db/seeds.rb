# The kinds of card, with their colour, their icon and what goes in them, General first: a new card starts as the first
# one (decisions 47 and 72). Running it again brings the ones already there up to date.
[
  [ "General", "#6b6b66", "info", "Lo básico de la empresa: a qué se dedica, cómo está armada y quién la dirige. Y lo que no encaja en otro tipo." ],
  [ "Decisiones", "#b83280", "decision", "Algo que hay que decidir o que ya se decidió, con las opciones y el porqué." ],
  [ "Trámites", "#2c7a7b", "stamp", "Gestiones ante organismos públicos (municipio, catastro, registros, ARCA): qué se pidió y en qué quedó." ],
  [ "Finanzas", "#2f855a", "money", "Lo económico de la empresa: cuentas, bancos, préstamos, deudas, impuestos y balances." ],
  [ "Propiedades", "#9c5b2e", "house", "Inmuebles y campos: qué son, dónde están, en qué estado y qué arreglos llevan." ],
  [ "Personal de empresa", "#c05621", "badge", "Quienes trabajan en la empresa: empleados, sueldos, cargas sociales, altas y bajas." ],
  [ "Contratos", "#6b46c1", "contract", "Acuerdos firmados con otros, como alquileres o ventas: qué dicen, cuánto y hasta cuándo." ],
  [ "Seguros", "#2b6cb0", "shield", "Pólizas: qué cubren, con qué aseguradora, cuánto cuestan y cuándo vencen." ],
  [ "Legales", "#9b2c2c", "gavel", "Juicios, denuncias, embargos y poderes: lo que pasa por un abogado, un escribano o un juez." ],
  [ "Proveedores", "#b7791f", "truck", "Quienes le venden o le dan un servicio a la empresa: qué dan, cuánto cobran y cómo se paga." ],
  [ "Contactos", "#65791a", "contacts", "A quién llamar: gente de afuera de la empresa, con su rol y cómo ubicarla. Los empleados van en Personal de empresa." ]
].each { |name, color, icon, description| Kind.find_or_initialize_by(name: name).update!(color: color, icon: icon, description: description) }

# The real organizations, from the seed folder outside the repo (never committed), when it's there.
folder = File.expand_path(ENV.fetch("ORGNOTES_SEED_DIR", "~/Projects/personal/orgnotes-data/seed"))

if Dir.exist?(folder)
  puts Organization::Import.new(folder).run
else
  puts "No seed folder at #{folder}, so nothing was loaded."
end
