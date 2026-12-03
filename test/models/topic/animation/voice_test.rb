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

  # A program in Piper's place for the block: a shell script that's given Piper's arguments, the WAV's path the fourth.
  def with_piper_as(script)
    with_piper = Rails.configuration.x.piper
    Dir.mktmpdir do |folder|
      bin = File.join(folder, "piper")
      File.write(bin, "#!/bin/sh\n#{script}\n")
      File.chmod(0o755, bin)
      Rails.configuration.x.piper = { bin: bin, voice: File.join(folder, "voice.onnx") }
      yield folder
    end
  ensure
    Rails.configuration.x.piper = with_piper
  end

  test "Piper is given the sentence and its voice, and what it writes is the sentence said" do
    with_piper_as(%(here="$(dirname "$0")"; cat > "$here/said"; echo "$2" > "$here/voice"; printf 'RIFFsaid' > "$4")) do |folder|
      assert_equal "RIFFsaid", Topic::Animation::Voice.speak("Hola a todos")
      assert_equal "Hola a todos", File.read(File.join(folder, "said"))
      assert_equal File.join(folder, "voice.onnx"), File.read(File.join(folder, "voice")).strip
    end
  end

  test "Piper failing is a voice error, with what it said went wrong" do
    with_piper_as(%(echo "loading" >&2; echo "no such voice" >&2; exit 3)) do
      error = assert_raises(Topic::Animation::Voice::Error) { Topic::Animation::Voice.speak("Hola") }
      assert_equal "Piper failed: no such voice\n", error.message
    end
  end

  test "a Piper that takes too long is killed, a voice error, and nothing is left running" do
    with_piper_as(%(echo $$ > "$(dirname "$0")/pid"; exec sleep 30)) do |folder|
      started = Time.current
      error = assert_raises(Topic::Animation::Voice::Error) { Topic::Animation::Voice.speak("Hola", within: 0.5) }

      assert_match(/\APiper took more than \d+ seconds\z/, error.message)
      assert_operator Time.current - started, :<, 5, "it didn't wait for Piper to end by itself"
      pid = File.read(File.join(folder, "pid")).to_i
      assert_raises(Errno::ESRCH) { Process.kill(0, pid) }
    end
  end

  test "Piper not set up is a voice error, not a crash" do
    with_piper = Rails.configuration.x.piper
    Rails.configuration.x.piper = {}

    error = assert_raises(Topic::Animation::Voice::Error) { Topic::Animation::Voice.speak("Hola") }
    assert_equal "Piper isn't set up (config.x.piper)", error.message
  ensure
    Rails.configuration.x.piper = with_piper
  end

  test "said by a time, each sentence gets what's left until then, and none is said once it's past" do
    with_piper_saying do |said, given|
      Topic::Animation::Voice.record([ "Hola", "Chau" ], by: 30.seconds.from_now)

      assert_equal 2, given.size
      given.each { |seconds| assert_operator seconds, :<=, 30 }

      error = assert_raises(Topic::Animation::Voice::Error) { Topic::Animation::Voice.record([ "Tarde" ], by: 1.second.ago) }
      assert_equal "No time left for the voice", error.message
      assert_equal [ "Hola", "Chau" ], said
    end
  end
end
