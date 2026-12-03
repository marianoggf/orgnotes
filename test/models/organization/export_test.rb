require "test_helper"

class Organization::ExportTest < ActiveSupport::TestCase
  test "every block type either reads as text or is left out, so a new one can't go missing from the file" do
    assert_equal (Block::TYPES + Block::MADE).sort, (Organization::Export::TEXT.keys + Organization::Export::SKIPPED).sort
  end

  test "a card's video goes as what its voice says" do
    video = topics(:papers).blocks.create!(type: "Block::Animation", content: { "scenes" => [
      { "technique" => "phrase", "says" => "Estos son los papeles.", "text" => "Papeles" },
      { "technique" => "closing", "says" => "Eso es todo.", "text" => "Fin" }
    ] })
    video.move_to(1)

    assert_includes Organization::Export.new(users(:mariano)).to_csv, %("Papeles","Estos son los papeles.\nEso es todo.\n\n☐ Firmar el acta)
  end

  test "it starts with a BOM and the Spanish headers, the company first" do
    csv = Organization::Export.new(users(:mariano)).to_csv

    assert csv.start_with?("﻿")
    assert_equal %("Empresa","Tipo","Título","Contenido","Creada","Actualizada","Creada por","Editada por"), csv.delete_prefix("﻿").lines.first.chomp
  end

  test "one row per saved card, its parts in order as text, pictures left out" do
    csv = Organization::Export.new(users(:mariano)).to_csv

    assert_includes csv, %("Aldea S.A.","General","Papeles","☐ Firmar el acta\n☑ Pedir la copia")
    assert_includes csv, %("Engorde de ganado en un campo de Mendoza.\n\nUspallata 1988, Guaymallén)
    assert_not_includes csv, "El acta firmada"
    assert_not_includes csv, %("Aldea S.A.","General","",)
  end

  test "a card only its creator sees stays out of everyone else's file" do
    topics(:papers).update!(published: false, creator: users(:ana))

    assert_not_includes Organization::Export.new(users(:mariano)).to_csv, "Papeles"
    assert_includes Organization::Export.new(users(:ana)).to_csv, "Papeles"
  end

  test "a deleted card stays out of everyone's file" do
    topics(:papers).soft_delete

    assert_not_includes Organization::Export.new(users(:mariano)).to_csv, "Papeles"
  end

  test "who made it and who made it as it is now go last, empty for a card from before" do
    topics(:papers).update!(creator: users(:mariano))
    topics(:papers).keep_version(user: users(:ana))
    csv = Organization::Export.new(users(:mariano)).to_csv

    assert_match %r{"Papeles",.*,"Mariano Gonzalez","#{users(:ana).name}"\r\n}m, csv
    assert_match %r{"A qué se dedican",[^\r]*,"",""\r\n}m, csv
  end

  test "quotes inside a field are doubled" do
    topics(:papers).update!(title: %(El "acta"))

    assert_includes Organization::Export.new(users(:mariano)).to_csv, %("El ""acta""")
  end
end
