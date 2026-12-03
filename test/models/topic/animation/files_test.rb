require "test_helper"

class Topic::Animation::FilesTest < ActiveSupport::TestCase
  include ActionDispatch::TestProcess::FixtureFile

  Files = Topic::Animation::Files

  setup do
    @card = topics(:papers)
    @documents = @card.blocks.create!(type: "Block::Document")
  end

  def made(name, type, data = "x")
    Rack::Test::UploadedFile.new(StringIO.new(data), type, original_filename: name)
  end

  # What Claude is given of the card's files, the way a video asks for it.
  def content
    Topic::Animation.new(topic: Topic.find(@card.id), user: users(:mariano)).files
  end

  def lines
    content.each_slice(2).map { |line, _block| line[:text] }
  end

  test "a card with no files gives Claude nothing to read" do
    assert_empty Topic::Animation.new(topic: topics(:people), user: users(:mariano)).files
  end

  test "Claude is given the card's PDFs and pictures as they are and what its Word and text files say, each after its line" do
    @documents.update!(new_files: [
      fixture_file_upload("acta.pdf", "application/pdf"), fixture_file_upload("nota.docx", Files::WORD),
      made("apuntes.txt", "text/plain", "Llamar al contador el lunes.")
    ])
    @documents.update!(content: @documents.content.each_with_index.map { |(id, label), at| [ id, at.zero? ? "El acta de marzo" : label ] })

    acta, pdf, nota, word, apuntes, text, photo, picture = content

    assert_equal %(Document "El acta de marzo" (acta.pdf):), acta[:text]
    assert_equal "document", pdf[:type]
    assert_equal({ type: "base64", media_type: "application/pdf", data: Base64.strict_encode64(file_fixture("acta.pdf").binread) }, pdf[:source])
    assert_equal %(Document "nota.docx":), nota[:text]
    assert_equal({ type: "text", text: "El alquiler vence el 12 de marzo.\nPaga Pérez & Cía, por transferencia." }, word)
    assert_equal %(Document "apuntes.txt":), apuntes[:text]
    assert_equal "Llamar al contador el lunes.", text[:text]
    assert_equal %(Picture 1, "photo.jpg":), photo[:text]
    assert_equal "image", picture[:type]
    assert_equal "image/jpeg", picture[:source][:media_type]
    assert_equal file_fixture("photo.jpg").binread, Base64.strict_decode64(picture[:source][:data])
  end

  test "what Claude can't read stays out: a video, an audio, an old Word file, a spreadsheet, a Word file that's broken" do
    @documents.update!(new_files: [
      made("asamblea.mp4", "video/mp4"), made("llamada.wav", "audio/wav"), made("viejo.doc", "application/msword"),
      made("cuentas.xlsx", "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"),
      made("roto.docx", Files::WORD, "PK\x05\x06 not a zip at all"), made("vacio.txt", "text/plain", "  ")
    ])

    assert_equal [ %(Picture 1, "photo.jpg":) ], lines
  end

  test "a file that isn't in storage is left out, and the rest is read" do
    @documents.update!(new_files: [ fixture_file_upload("acta.pdf", "application/pdf"), made("apuntes.txt", "text/plain", "Hola") ])
    @documents.files.blobs.find_by!(filename: "acta.pdf").then { |blob| blob.service.delete(blob.key) }

    assert_equal [ %(Document "apuntes.txt":), %(Picture 1, "photo.jpg":) ], lines
  end

  test "a picture bigger than Claude takes is left out, and of many pictures the first twenty go, by their number" do
    picture = blocks(:papers_picture)
    stub_const(Assistant::Conversation, :LIMITS, { "image" => 10.bytes, "document" => 20.megabytes }) do
      assert_empty content
    end

    picture.update!(new_files: Array.new(21) { |at| made("foto-#{at + 2}.png", "image/png") })

    assert_equal 20, lines.size
    assert_equal [ %(Picture 1, "photo.jpg":), %(Picture 20, "foto-20.png":) ], lines.values_at(0, -1)
  end

  test "the documents go first and one video carries so much: PDFs up to their share, then what fits of the rest" do
    @documents.update!(new_files: [
      fixture_file_upload("acta.pdf", "application/pdf"), made("otra.pdf", "application/pdf", "%PDF-1.4 otra"),
      made("apuntes.txt", "text/plain", "Hola")
    ])
    pdf = file_fixture("acta.pdf").size

    stub_const(Files, :PDFS, pdf + 5) do
      assert_equal [ %(Document "acta.pdf":), %(Document "apuntes.txt":), %(Picture 1, "photo.jpg":) ], lines, "the second PDF is past the PDFs' share"
    end
    stub_const(Files, :BUDGET, pdf + 13 + 4) do
      assert_equal [ %(Document "acta.pdf":), %(Document "otra.pdf":), %(Document "apuntes.txt":) ], lines, "no room left for the picture"
    end
    stub_const(Files, :TEXT, 3) do
      assert_equal "...", content[5][:text], "a long text is cut"
    end
  end
end
