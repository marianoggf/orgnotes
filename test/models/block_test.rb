require "test_helper"

class BlockTest < ActiveSupport::TestCase
  include ActionDispatch::TestProcess::FixtureFile
  test "finds the class for each type" do
    assert_equal Block::Event, Block.class_for("event")
    assert_equal Block::People, Block.class_for(:people)
    assert_nil Block.class_for("date")
    assert_equal Block::TYPES, Block::TYPES.map { |key| Block.class_for(key).new.type_key }
  end

  test "a new block starts empty, last in its topic" do
    text = topics(:about).blocks.create!(type: "Block::Text")
    list = topics(:about).blocks.create!(type: "Block::List")

    assert_equal "", text.content
    assert_equal [], list.content
    assert_equal [ 3, 4 ], [ text.position, list.position ]
    assert text.empty?
  end

  test "blocks just added move together to a position, and know the block after them" do
    first, second = topics(:about).blocks.ordered.to_a
    added = [ topics(:about).blocks.create!(type: "Block::Text"), topics(:about).blocks.create!(type: "Block::List") ]

    Block.insert_at(added, 2)

    assert_equal [ first, *added, second ].map(&:id), topics(:about).blocks.ordered.ids
    assert_equal second, added.last.following
    assert_nil second.reload.following
  end

  test "each shape takes only its own content" do
    valid = {
      Block::Text => "Hola", Block::List => [ "uno", "dos" ], Block::Todo => [ [ false, "Llamar" ] ],
      Block::Event => [ [ "15 ene 2027", "Vence" ] ], Block::Link => [ "example.com" ]
    }
    valid.each { |klass, content| assert klass.new(topic: topics(:about), content: content).valid?, klass.name }

    invalid = {
      Block::Text => [ "Hola" ], Block::List => "uno", Block::Todo => [ [ "no", "Llamar" ] ],
      Block::People => [ [ "Solo el nombre" ] ], Block::Picture => [ [ 0, "No está adjunta" ] ]
    }
    invalid.each { |klass, content| assert_not klass.new(topic: topics(:about), content: content).valid?, klass.name }
  end

  test "a file's row points at one of its own files" do
    assert blocks(:papers_picture).valid?
    assert_equal "photo.jpg", blocks(:papers_picture).files.first.filename.to_s
  end

  test "plain text and peek read each type" do
    assert_equal "Firmar el acta\nPedir la copia", blocks(:papers_todo).plain_text
    assert_equal "$1.200.000 el alquiler", blocks(:shed_numbers).plain_text
    assert_equal "15 ene 2027: Vence", Block::Event.new(content: [ [ "15 ene 2027", "Vence" ] ]).plain_text
    assert_equal "El acta firmada", blocks(:papers_picture).plain_text
    assert_equal "", blocks(:papers_picture).peek
    assert_equal "Firmar el acta · Pedir la copia", blocks(:papers_todo).peek
  end

  test "empty means nothing written" do
    assert Block::Todo.new(content: [ [ false, " " ] ]).empty?
    assert Block::People.new(content: [ [ "", "" ] ]).empty?
    assert_not Block::People.new(content: [ [ "", "Contador" ] ]).empty?
    assert_not blocks(:papers_picture).empty?
  end

  test "moving a block renumbers blocks of every type" do
    places = blocks(:about_places)

    places.move_to(1)

    assert_equal [ blocks(:about_places), blocks(:about_text) ], topics(:about).blocks.reload.to_a
    assert_equal [ 1, 2 ], topics(:about).blocks.pluck(:position)
  end

  test "the form's lines become content, by shape" do
    todo = blocks(:papers_todo)
    todo.update!(lines: { "0" => { done: "1", text: "Firmar" }, "17" => { done: "0", text: "" } })
    assert_equal [ [ true, "Firmar" ], [ false, "" ] ], todo.content

    people = blocks(:people_list)
    people.update!(lines: { "0" => { first: "Omar", second: "Empleado" } })
    assert_equal [ [ "Omar", "Empleado" ] ], people.content

    list = topics(:about).blocks.create!(type: "Block::List")
    list.update!(lines: { "0" => { text: "uno" }, "1" => { text: "dos" } })
    assert_equal [ "uno", "dos" ], list.content
  end

  test "uploads are added after the files it has, of its own kind only" do
    picture = blocks(:papers_picture)

    picture.update!(new_files: [ fixture_file_upload("photo.jpg", "image/jpeg"), fixture_file_upload("acta.pdf", "application/pdf") ])

    assert_equal 2, picture.files.count
    assert_equal [ "El acta firmada", "" ], picture.content.map(&:last)

    document = topics(:papers).blocks.create!(type: "Block::Document")
    document.update!(new_files: [ fixture_file_upload("acta.pdf", "application/pdf") ])
    assert_equal [ [ "acta.pdf", "acta.pdf" ] ], document.files_with_labels.map { |blob, label| [ blob.filename.to_s, label ] }
  end

  test "an audio takes a WhatsApp voice note the browser sent without its kind, named after its file" do
    audio = topics(:papers).blocks.create!(type: "Block::Audio")

    audio.update!(new_files: [ fixture_file_upload("nota_de_voz.opus", "application/octet-stream"), fixture_file_upload("acta.pdf", "application/pdf") ])

    assert_equal [ [ "nota_de_voz.opus", "nota_de_voz.opus", "audio/ogg" ] ],
      audio.files_with_labels.map { |blob, label| [ blob.filename.to_s, label, blob.content_type ] }
    assert_equal "nota_de_voz.opus", audio.peek
    assert_equal({ type: "audio", files: [ "nota_de_voz.opus" ] }, audio.to_assistant)
  end

  test "files already stored become a block for each picture, video and audio, and one for the documents" do
    topic = topics(:new_draft)
    blobs = %w[ acta.pdf nota_de_voz.opus photo.jpg nota.docx ].map { |name| ActiveStorage::Blob.create_and_upload!(io: file_fixture(name).open, filename: name) }

    Block.create_from_blobs(topic, blobs)

    assert_equal %w[ document audio picture ], topic.blocks.ordered.map(&:type_key)
    assert_equal [ "nota_de_voz.opus" ], topic.blocks.ordered.second.content.map(&:last)
  end

  test "what a version keeps of it has no empty lines" do
    block = Block::Todo.create!(topic: topics(:new_draft), content: [ [ false, "Llamar" ], [ false, " " ] ])

    assert_equal({ "type" => "Block::Todo", "content" => [ [ false, "Llamar" ] ] }, block.to_version)
  end

  test "a block made again from a version has its files" do
    kept = blocks(:papers_picture).to_version

    block = Block.rebuild(kept, topic: topics(:new_draft), position: 1)

    assert_equal blocks(:papers_picture).content, block.content
    assert_equal blocks(:papers_picture).files.blobs, block.files.blobs
  end

  test "a copy shares the files" do
    copy = blocks(:papers_picture).copy_to(topics(:new_draft))

    assert_equal blocks(:papers_picture).content, copy.content
    assert_equal blocks(:papers_picture).files.blobs, copy.files.blobs
  end

  test "an audio that was transcribed tells the assistant what it says, and one that wasn't only its name" do
    said, quiet = Array.new(2) { stored("nota_de_voz.opus") }
    said.update!(metadata: said.metadata.merge("transcript" => "El techista pasa el lunes."))
    audio = topics(:papers).blocks.create!(type: "Block::Audio", content: [ [ said.id, "Del techista" ], [ quiet.id, "" ] ], files: [ said, quiet ])

    assert_equal [ [ "Del techista", "El techista pasa el lunes." ] ], audio.transcripts
    assert_equal({ type: "audio", files: [ "Del techista", "nota_de_voz.opus" ], transcripts: [ { file: "Del techista", says: "El techista pasa el lunes." } ] }, audio.to_assistant)
    assert_empty topics(:papers).blocks.create!(type: "Block::Text", content: "Hola").transcripts
  end
end
