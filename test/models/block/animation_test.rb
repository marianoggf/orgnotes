require "test_helper"

class Block::AnimationTest < ActiveSupport::TestCase
  def video
    audio = ActiveStorage::Blob.create_and_upload!(io: StringIO.new("RIFF"), filename: "video.wav", content_type: "audio/wav")
    topics(:papers).blocks.create!(type: "Block::Animation", files: [ audio, active_storage_blobs(:photo) ], content: {
      "audio" => audio.id, "length" => 5.0, "scenes" => [
        { "technique" => "photo", "says" => "El acta firmada.", "picture" => active_storage_blobs(:photo).id, "caption" => "El acta" },
        { "technique" => "closing", "says" => "Eso es todo.", "text" => "Fin" }
      ]
    })
  end

  test "it reads as what its voice says, and the assistant reads it so" do
    assert_equal "El acta firmada.\nEso es todo.", video.plain_text
    assert_equal({ type: "animation", says: [ "El acta firmada.", "Eso es todo." ] }, video.to_assistant)
    assert_equal "", video.peek
    assert_raises(ArgumentError) { video.assistant_content = { "text" => "Hola" } }
  end

  test "it's only valid with the files its script names" do
    block = topics(:papers).blocks.new(type: "Block::Animation", content: { "audio" => 123, "scenes" => [] })

    assert_not block.valid?
  end

  test "a version brings back its voice and the pictures it shows" do
    kept = video.to_version
    again = Block.from_version(kept, topic: topics(:papers), position: 1)

    assert_instance_of Block::Animation, again
    assert_equal kept["content"]["audio"], again.audio.id
    assert_includes again.files.blobs, active_storage_blobs(:photo)
  end

  test "the form doesn't offer it" do
    assert_not_includes Block::TYPES, "animation"
    assert_nil Block.class_for("animation")
  end
end
