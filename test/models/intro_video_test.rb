require "test_helper"

class IntroVideoTest < ActiveSupport::TestCase
  setup do
    @folder = Pathname.new(Dir.mktmpdir)
    @video = IntroVideo.new(audio: @folder.join("audio/voice.mp3"), timeline: @folder.join("voice.json"))
  end

  teardown { @folder.rmtree }

  test "the recording in the repository says what the locale says" do
    assert IntroVideo.new.recorded?, "What the video says changed: record its voice again with bin/rails intro_video:record"
  end

  test "the video lasts no more than a minute and a half" do
    assert_operator IntroVideo.new.length, :<=, IntroVideo::LONGEST
  end

  test "its scenes are the script's, one after the other from the start to the end" do
    video = IntroVideo.new
    scenes = video.scenes

    assert_equal video.script.keys.map(&:to_s), scenes.map(&:key)
    assert_equal video.script.values.pluck(:title), scenes.map(&:title)
    assert_equal 0.0, scenes.first.start
    scenes.each_cons(2) { |before, after| assert_in_delta before.start + before.length, after.start, 0.001 }
    assert_in_delta video.length, scenes.last.start + scenes.last.length, 0.001
    assert scenes.all? { |scene| scene.length > 2 }
  end

  test "recording keeps the audio and when each word of each scene is said" do
    said = nil
    @video.define_singleton_method(:speak) { |text| said = text; IntroVideoTest.spoken(text) }

    @video.record

    assert_equal @video.script.values.pluck(:says).join("\n\n"), said
    assert_equal "a" * 32_000, @folder.join("audio/voice.mp3").read
    assert @video.recorded?
    assert_equal 2.0, @video.length
    first, second = @video.scenes.first(2)
    assert_equal 0.0, first.at(IntroVideo::Scene.plain(first.says.split.first))
    assert_in_delta 0.1 * first.says.size, first.at("$"), 0.001
    assert_in_delta 0.1 * (first.says.size + 1), second.start, 0.001, "a scene starts halfway through the pause before it"
    assert_in_delta 0.1, second.at(IntroVideo::Scene.plain(second.says.split.first)), 0.001
  end

  test "a recording of other words is not the video's" do
    @video.define_singleton_method(:speak) { |text| IntroVideoTest.spoken(text) }
    @video.record
    timeline = @folder.join("voice.json")
    timeline.write(timeline.read.sub(@video.script.values.first[:says].to_json, "Otra cosa.".to_json))

    assert_not IntroVideo.new(audio: @folder.join("audio/voice.mp3"), timeline: timeline).recorded?
  end

  test "without a recording there is no video" do
    assert_not @video.recorded?
  end

  test "it says so when ElevenLabs times other characters than the ones sent" do
    @video.define_singleton_method(:speak) { |text| IntroVideoTest.spoken(text[0..-2]) }

    error = assert_raises(RuntimeError) { @video.record }
    assert_match(/timed \d+ characters of the \d+ sent/, error.message)
  end

  # ElevenLabs' answer to a text: two seconds of audio, and each character said in a tenth of a second.
  def self.spoken(text)
    { "audio_base64" => Base64.strict_encode64("a" * 32_000),
      "alignment" => { "characters" => text.chars,
        "character_start_times_seconds" => text.size.times.map { |index| (index * 0.1).round(1) },
        "character_end_times_seconds" => text.size.times.map { |index| ((index + 1) * 0.1).round(1) } } }
  end
end
