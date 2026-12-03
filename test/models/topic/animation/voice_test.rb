require "test_helper"

class Topic::Animation::VoiceTest < ActiveSupport::TestCase
  test "the sentences go one after the other in one WAV, each scene with silence before and after" do
    with_piper_saying do |said|
      audio = Topic::Animation::Voice.record([ "Hola a todos", "Chau" ])

      assert_equal [ "Hola a todos", "Chau" ], said
      assert_equal [ [ 0.0, 1.6 ], [ 1.6, 1.4 ] ], audio.timings
      wav = Topic::Animation::Voice::Wav.new(audio.wav)
      assert_in_delta 3.0, wav.seconds, 0.001
    end
  end

  test "Piper missing is a voice error" do
    with_piper = Rails.configuration.x.piper
    Rails.configuration.x.piper = { bin: "/nowhere/piper", voice: "/nowhere/voice.onnx" }

    error = assert_raises(Topic::Animation::Voice::Error) { Topic::Animation::Voice.speak("Hola") }
    assert_equal "Piper isn't installed at /nowhere/piper", error.message
  ensure
    Rails.configuration.x.piper = with_piper
  end
end
