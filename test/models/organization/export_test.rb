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

  test "with the files it's a zip: the CSV, and each card's files in its company's folder" do
    export = Organization::Export.new(users(:mariano), files: true)
    files = unzipped(export.data)

    assert_equal "affari-ferrari-#{Date.current.iso8601}.zip", export.filename
    assert_equal "application/zip", export.content_type
    assert_equal [ "Aldea S.A/Papeles/photo.jpg", "Tarjetas.csv" ], files.keys.sort
    assert_equal file_fixture("photo.jpg").binread, files["Aldea S.A/Papeles/photo.jpg"]
    assert_equal Organization::Export.new(users(:mariano)).to_csv.b, files["Tarjetas.csv"]
  end

  test "an audio goes in the zip as it is, and stays out of the CSV while nobody transcribed it" do
    blob = ActiveStorage::Blob.create_and_upload!(io: file_fixture("nota_de_voz.opus").open, filename: "nota_de_voz.opus")
    topics(:papers).blocks.create!(type: "Block::Audio", content: [ [ blob.id, "nota_de_voz.opus" ] ], files: [ blob ])
    export = Organization::Export.new(users(:mariano), files: true)

    assert_equal file_fixture("nota_de_voz.opus").binread, unzipped(export.data)["Aldea S.A/Papeles/nota_de_voz.opus"]
    assert_no_match "nota_de_voz", Organization::Export.text_of(topics(:papers))
  end

  test "what a transcribed audio or video says goes in the CSV, after its name" do
    audio, clip = stored("nota_de_voz.opus"), ActiveStorage::Blob.create_and_upload!(io: StringIO.new("x"), filename: "galpon.mp4", content_type: "video/mp4", identify: false)
    audio.update!(metadata: audio.metadata.merge("transcript" => "El techista pasa el lunes."))
    clip.update!(metadata: clip.metadata.merge("transcript" => "Acá se ve la gotera."))
    topics(:papers).blocks.create!(type: "Block::Audio", content: [ [ audio.id, "Del techista" ] ], files: [ audio ])
    topics(:papers).blocks.create!(type: "Block::Video", content: [ [ clip.id, "" ] ], files: [ clip ])

    text = Organization::Export.text_of(topics(:papers))

    assert_includes text, "Del techista: El techista pasa el lunes."
    assert_includes text, "galpon.mp4: Acá se ve la gotera."
  end

  test "the zip holds only the files of the cards the user sees" do
    topics(:papers).update!(published: false, creator: users(:ana))

    assert_equal [ "Tarjetas.csv" ], unzipped(Organization::Export.new(users(:mariano), files: true).data).keys
  end

  test "two files with one name both go in, and a title is made safe as a folder name" do
    blocks(:papers_picture).files.attach(io: file_fixture("photo.jpg").open, filename: "PHOTO.jpg")
    blocks(:papers_picture).update!(content: blocks(:papers_picture).files.blobs.map { |blob| [ blob.id, "" ] })
    topics(:papers).update!(title: "Papeles / 2026.")

    assert_equal [ "Aldea S.A/Papeles - 2026/PHOTO (2).jpg", "Aldea S.A/Papeles - 2026/photo.jpg", "Tarjetas.csv" ],
      unzipped(Organization::Export.new(users(:mariano), files: true).data).keys.sort
  end

  test "names with accents are marked as UTF-8, so Windows shows them right" do
    topics(:papers).update!(title: "Escritura del año")
    data = Organization::Export.new(users(:mariano), files: true).data

    assert_includes unzipped(data).keys, "Aldea S.A/Escritura del año/photo.jpg"
    Zip::InputStream.open(StringIO.new(data)) do |zip|
      while (entry = zip.get_next_entry)
        assert_predicate entry.gp_flags & Zip::Entry::EFS, :positive?, "#{entry.name} isn't marked as UTF-8" unless entry.name.ascii_only?
      end
    end
  end

  test "a file that is gone from storage is left out, and the rest still downloads" do
    blocks(:papers_picture).files.attach(io: file_fixture("acta.pdf").open, filename: "gone.pdf")
    blocks(:papers_picture).update!(content: blocks(:papers_picture).files.blobs.map { |blob| [ blob.id, "" ] })
    gone = blocks(:papers_picture).files.blobs.find_by!(filename: "gone.pdf")
    gone.service.delete(gone.key)

    assert_equal [ "Aldea S.A/Papeles/photo.jpg", "Tarjetas.csv" ], unzipped(Organization::Export.new(users(:mariano), files: true).data).keys.sort
  end

  test "quotes inside a field are doubled" do
    topics(:papers).update!(title: %(El "acta"))

    assert_includes Organization::Export.new(users(:mariano)).to_csv, %("El ""acta""")
  end

  private
    # What the zip holds: each file's path and its bytes.
    def unzipped(data)
      files = {}
      Zip::InputStream.open(StringIO.new(data)) do |zip|
        while (entry = zip.get_next_entry)
          files[entry.name.dup.force_encoding("UTF-8")] = zip.read.b
        end
      end
      files
    end
end
