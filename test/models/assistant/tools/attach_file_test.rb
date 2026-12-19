require "test_helper"

class Assistant::Tools::AttachFileTest < ActiveSupport::TestCase
  include ActionDispatch::TestProcess::FixtureFile

  setup do
    @conversation = assistant_conversations(:on_draft)
    @draft = topics(:new_draft)
    @tool = Assistant::Tools::AttachFile.new(@conversation)
    @conversation.ask("Ponelos en la tarjeta", files: [ fixture_file_upload("photo.jpg", "image/jpeg"), fixture_file_upload("acta.pdf", "application/pdf") ])
  end

  test "a picture the user attached goes on the card as a picture block, with its caption, keeping the same file" do
    result = @tool.call("name" => "photo.jpg", "caption" => " El campo ")

    block = @draft.blocks.sole
    assert_equal "Added. Its id is #{block.id}.", result
    assert_instance_of Block::Picture, block
    blob, caption = block.files_with_labels.sole
    assert_equal [ "photo.jpg", "El campo" ], [ blob.filename.to_s, caption ]
    assert_equal @conversation.messages.last.files.blobs.first, blob
  end

  test "a PDF goes on as a document block, named as its file, before the block asked for" do
    first = @draft.blocks.create!(type: "Block::Text", content: "Hola")

    @tool.call("name" => "acta.pdf", "before" => first.id.to_s)

    document = @draft.blocks.order(:position).first
    assert_instance_of Block::Document, document
    assert_equal [ [ "acta.pdf", "acta" ] ], document.files_with_labels.map { |blob, label| [ blob.filename.to_s, label ] }
  end

  test "a file nobody attached adds nothing and tells Claude which there are" do
    error = assert_raises(Assistant::Tools::Error) { @tool.call("name" => "plano.pdf") }

    assert_equal "No file called \"plano.pdf\" was attached. Attached: photo.jpg, acta.pdf.", error.message
    assert_empty @draft.blocks
  end

  test "an audio goes on as an audio block under its name, a video as a video block, and a Word file as a document" do
    video = Rack::Test::UploadedFile.new(StringIO.new("x"), "video/mp4", original_filename: "galpon.mp4")
    @conversation.ask("Y estos", files: [ fixture_file_upload("nota_de_voz.opus", "audio/ogg"), video, fixture_file_upload("nota.docx", Topic::Animation::Files::WORD) ])

    @tool.call("name" => "nota_de_voz.opus")
    @tool.call("name" => "galpon.mp4")
    @tool.call("name" => "nota.docx")

    audio, clip, document = @draft.blocks.order(:position).to_a
    assert_instance_of Block::Audio, audio
    assert_equal [ [ "nota_de_voz.opus", "nota_de_voz.opus" ] ], audio.files_with_labels.map { |blob, label| [ blob.filename.to_s, label ] }
    assert_instance_of Block::Video, clip
    assert_equal [ "galpon.mp4" ], clip.files_with_labels.map { |blob, _| blob.filename.to_s }
    assert_instance_of Block::Document, document
    assert_equal [ [ "nota.docx", "nota" ] ], document.files_with_labels.map { |blob, label| [ blob.filename.to_s, label ] }
  end
end
