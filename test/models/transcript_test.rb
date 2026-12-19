require "test_helper"

class TranscriptTest < ActiveSupport::TestCase
  test "an audio and a video are listened to, nothing else" do
    assert Transcript.heard?(stored("nota_de_voz.opus"))
    assert Transcript.heard?(ActiveStorage::Blob.create_and_upload!(io: StringIO.new("x"), filename: "clip.mp4", content_type: "video/mp4", identify: false))
    assert_not Transcript.heard?(stored("acta.pdf"))
    assert_not Transcript.heard?(stored("photo.jpg"))
  end

  test "what a file says is asked once, and kept with the file" do
    blob = stored("nota_de_voz.opus")
    assert_nil Transcript.read(blob)

    with_transcribing("El techista pasa el lunes.") do |heard|
      assert_equal "El techista pasa el lunes.", Transcript.of(blob)
      assert_equal "El techista pasa el lunes.", Transcript.of(ActiveStorage::Blob.find(blob.id))
      assert_equal [ "nota_de_voz.opus" ], heard
    end

    assert_equal "El techista pasa el lunes.", Transcript.read(blob.reload)
    assert blob.metadata["identified"], "what the file already knew of itself stays"
  end

  test "a recording where nothing is said keeps an empty transcript, so it isn't asked again" do
    blob = stored("nota_de_voz.opus")

    with_transcribing("") do |heard|
      2.times { assert_equal "", Transcript.of(blob.reload) }
      assert_equal 1, heard.size
    end
    assert_nil Transcript.read(blob)
  end

  test "it sends the file to ElevenLabs with the key, and takes the text of its answer" do
    transcript = Transcript.new(stored("nota_de_voz.opus"))
    sent = nil
    transcript.define_singleton_method(:key) { "una-clave" }
    transcript.define_singleton_method(:post) do |file|
      sent = file.read
      Net::HTTPOK.new("1.1", "200", "OK").tap { |response| response.instance_variable_set(:@read, true); response.body = { text: "  Hola,   qué tal.  " }.to_json }
    end

    assert_equal "Hola, qué tal.", transcript.text
    assert_equal file_fixture("nota_de_voz.opus").binread, sent
  end

  test "an answer that isn't a success, or isn't what was expected, is an error that says so" do
    transcript = Transcript.new(stored("nota_de_voz.opus"))
    transcript.define_singleton_method(:post) do |_file|
      Net::HTTPUnauthorized.new("1.1", "401", "").tap { |response| response.instance_variable_set(:@read, true); response.body = "missing_permissions" }
    end
    error = assert_raises(Transcript::Error) { transcript.text }
    assert_match "401", error.message

    transcript.define_singleton_method(:post) { |_file| raise SocketError }
    assert_raises(Transcript::Error) { transcript.text }
  end
end
