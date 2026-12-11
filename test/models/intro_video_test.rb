require "test_helper"

class IntroVideoTest < ActiveSupport::TestCase
  setup do
    @folder = Pathname.new(Dir.mktmpdir)
    @video = IntroVideo.new(audio: @folder.join("audio/video.mp3"), timeline: @folder.join("voice.json"),
      spoken: @folder.join("spoken/voice.mp3"))
    @video.define_singleton_method(:mix) { @mixed = true }
    @video.define_singleton_method(:pause) { |cuts| @paused = cuts }
    @video.define_singleton_method(:quiet) { |from, to| ((from + to) / 2).round(3) }
  end

  teardown { @folder.rmtree }

  test "the recording in the repository says what the locale says, for each video" do
    IntroVideo::VIDEOS.each_key do |name|
      assert IntroVideo.new(name).recorded?, "What the #{name} video says changed: record its voice again with bin/rails intro_video:record[#{name}]"
    end
  end

  test "the audio the page plays is as long as the voice it was mixed from, for each video" do
    IntroVideo::VIDEOS.each_key do |name|
      video = IntroVideo.new(name)
      assert_in_delta video.length, video.audio_path.size.to_f / IntroVideo::BYTES_A_SECOND, 0.2,
        "The #{name} voice changed and the audio didn't: mix them again with bin/rails intro_video:mix[#{name}]"
      assert_in_delta video.spoken_path.size, video.audio_path.size, 0.2 * IntroVideo::BYTES_A_SECOND
    end
  end

  test "each video's audio is its own asset, its music under it" do
    assert_equal "intro_video.mp3", IntroVideo.new.asset
    assert_equal "claude_use_video.mp3", IntroVideo.new(:claude_use).asset
    assert_equal IntroVideo.new(:claude_install).music, IntroVideo.new(:claude_use).music, "Claude's two videos share their music"
    assert_not_equal IntroVideo.new.music, IntroVideo.new(:claude_use).music
    assert_equal "faqs/claude_video", IntroVideo.new(:claude_install).views
  end

  test "mixing puts the music under the voice, in an audio as long as the voice" do
    skip "needs ffmpeg" unless system("ffmpeg", "-version", out: File::NULL, err: File::NULL)
    audio = @folder.join("audio/video.mp3")

    IntroVideo.new(audio: audio).mix

    assert_in_delta IntroVideo.new.length, audio.size.to_f / IntroVideo::BYTES_A_SECOND, 0.2
    assert_not_equal IntroVideo.new.spoken_path.binread, audio.binread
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

  test "between two pages of the app a scene slides in to the deeper one and out to the shallower, and fades otherwise" do
    scenes = IntroVideo.new.scenes.index_by(&:key)

    assert_equal [ nil, nil ], scenes["intro"].then { |scene| [ scene.enters, scene.leaves ] }, "no page of the app"
    assert_equal [ nil, "in" ], scenes["home"].then { |scene| [ scene.enters, scene.leaves ] }, "from the companies to a company"
    assert_equal [ "in", nil ], scenes["cards"].then { |scene| [ scene.enters, scene.leaves ] }, "it ends on a card, as the next starts"
    assert_equal [ nil, nil ], scenes["assistant"].then { |scene| [ scene.enters, scene.leaves ] }, "a card's form, and then a card's form again"
    assert_equal [ nil, "out" ], scenes["edit"].then { |scene| [ scene.enters, scene.leaves ] }, "from a card's form back to the company"
    assert_equal [ "out", nil ], scenes["search"].then { |scene| [ scene.enters, scene.leaves ] }, "the widget after it is on the company too"
    assert_equal [ nil, nil ], scenes["widget"].then { |scene| [ scene.enters, scene.leaves ] }, "the questions after it are no page"
    assert_equal [ nil, nil ], scenes["outro"].then { |scene| [ scene.enters, scene.leaves ] }
    assert_equal [ nil, nil ], scenes["security"].then { |scene| [ scene.enters, scene.leaves ] }, "no page of the app"
    assert_equal [ nil, nil ], scenes["feedback"].then { |scene| [ scene.enters, scene.leaves ] }, "it ends on who reads the idea, no page"
    assert_equal [ nil, nil ], scenes["closing"].then { |scene| [ scene.enters, scene.leaves ] }
    assert_equal scenes.values.map(&:leaves).first(scenes.size - 1), scenes.values.map(&:enters).drop(1), "one leaves the way the next comes in"
  end

  test "a demo follows the voice: its cues hang on words its scene says, and go forward in seconds and through its loop" do
    scenes = IntroVideo.new.scenes.index_by(&:key)

    assert_equal IntroVideo::CUES.keys, scenes.values.select(&:cues).map(&:key)
    assert_nil scenes["intro"].cues
    IntroVideo::CUES.each_key do |key|
      cues = scenes[key].cues
      assert_equal [ 0.0, 0 ], cues.first, key
      cues.each_cons(2) do |(at, percent), (later, further)|
        assert_operator later, :>, at, "#{key}: #{further}% comes before #{percent}%"
        assert_operator further, :>=, percent, key
      end
      assert_operator cues.last.first, :<=, scenes[key].length + 0.5, key
      assert_operator cues.last.last, :<=, 96, "#{key}: the demo starts over after that"
    end
  end

  test "recording keeps the audio and when each word of each scene is said" do
    said = nil
    @video.define_singleton_method(:speak) { |text| said = text; IntroVideoTest.spoken(text) }

    @video.record

    assert_equal @video.script.values.pluck(:says).join("\n\n"), said
    assert_equal "a" * 32_000, @folder.join("spoken/voice.mp3").read
    assert @video.instance_variable_get(:@mixed), "the music goes under the new voice"
    assert @video.recorded?
    assert_equal 2.0, @video.length
    first, second = @video.scenes.values_at(1, 2)
    assert_equal 0.0, @video.scenes.first.at(IntroVideo::Scene.plain(@video.scenes.first.says.split.first))
    assert_in_delta second.start - 0.1, first.start + first.at("$"), 0.001
    assert_in_delta 0.1, second.at(IntroVideo::Scene.plain(second.says.split.first)), 0.001, "a scene that slides in starts halfway through the pause before it"
  end

  test "recording puts silence in the voice: a breath where a scene fades into the next, and where a scene waits or stays" do
    @video.define_singleton_method(:speak) { |text| IntroVideoTest.spoken(text) }

    @video.record

    scenes = @video.scenes
    says = scenes.map(&:says)
    # As it was spoken, a tenth of a second a character and two characters between scenes.
    spoken = says.each_index.map { |index| 0.1 * (says.first(index).sum(&:size) + 2 * index) }
    silences = scenes.each_index.drop(1).to_h do |index|
      fade = scenes[index].enters ? 0 : IntroVideo::BREATH
      stays = IntroVideo::LINGERS.fetch(scenes[index - 1].key, 0)
      [ index, { lasts: fade + stays + IntroVideo::WAITS.fetch(scenes[index].key, 0), starts: stays + fade / 2 } ]
    end
    cuts = @video.instance_variable_get(:@paused)
    last = [ 1.95, IntroVideo::LINGERS.fetch(scenes.last.key) ]
    assert_equal silences.select { |_, silence| silence[:lasts] > 0 }.map { |index, silence| [ (spoken[index] - 0.1).round(3), silence[:lasts].round(3) ] } + [ last ], cuts,
      "the voice is cut where it is quiet between those scenes, and at its end for the last one to stay"
    assert_operator cuts.size, :<, scenes.size, "none where a scene slides to the next"
    later = 0
    scenes.each_with_index do |scene, index|
      silence = silences.fetch(index, { lasts: 0, starts: 0 })
      assert_in_delta spoken[index] - 0.1 + later + silence[:starts], scene.start, 0.002, "#{scene.key} starts" unless index.zero?
      later += silence[:lasts]
      assert_in_delta spoken[index] + later, scene.start + scene.at(IntroVideo::Scene.plain(scene.says.split.first)), 0.002, "#{scene.key} is said after #{later} seconds of silence"
    end
    home, closing = scenes.index_by(&:key).values_at("home", "closing")
    assert_in_delta IntroVideo::BREATH / 2 + IntroVideo::WAITS["home"] + 0.1, home.at(IntroVideo::Scene.plain(home.says.split.first)), 0.002, "the home page is looked at for a moment before it is spoken of"
    intro, feedback = scenes.index_by(&:key).values_at("intro", "feedback")
    assert_in_delta IntroVideo::LINGERS["intro"] + 0.1 + IntroVideo::BREATH / 2, intro.length - intro.at("$"), 0.002, "the first scene stays after its voice, for its answer to be read"
    assert_in_delta IntroVideo::LINGERS["feedback"] + 0.1 + IntroVideo::BREATH / 2, feedback.length - feedback.at("$"), 0.002, "the idea's scene stays after its voice"
    assert_nil closing.enters
  end

  test "a pause goes where the voice is quiet, not halfway between two words' times" do
    skip "needs ffmpeg" unless system("ffmpeg", "-version", out: File::NULL, err: File::NULL)
    spoken = @folder.join("tone.mp3")
    # A second of a tone, 0.4 of silence, and a tone again: the words' times say the pause is at 1.5.
    system("ffmpeg", "-y", "-loglevel", "error", "-f", "lavfi", "-i", "sine=frequency=300:duration=3", "-af", "volume=enable='between(t,1,1.4)':volume=0",
      "-c:a", "libmp3lame", "-b:a", "128k", spoken.to_s, exception: true)

    cut = IntroVideo.new(spoken: spoken).send(:quiet, 1.45, 1.55)

    assert_in_delta 1.2, cut, 0.06
  end

  test "a scene says when the voice is speaking in it, a stretch for each run of words" do
    scene = IntroVideo::Scene.new(key: "one", title: "", says: "Uno dos. Tres", start: 10.0, length: 5,
      words: [ [ "uno", 10.5, 10.9 ], [ "dos", 11.0, 11.4 ], [ "tres", 12.0, 12.6 ] ])

    assert_equal [ [ 0.5, 0.9 ], [ 2.0, 0.6 ] ], scene.phrases
    assert_equal [ [ 0.5, 2.1 ] ], scene.phrases(1)
    assert_equal [ [ "Uno", 0.5 ], [ "dos.", 1.0 ] ], scene.said("uno", "dos")
  end

  test "a recording of other words is not the video's" do
    @video.define_singleton_method(:speak) { |text| IntroVideoTest.spoken(text) }
    @video.record
    timeline = @folder.join("voice.json")
    timeline.write(timeline.read.sub(@video.script.values.first[:says].to_json, "Otra cosa.".to_json))

    assert_not IntroVideo.new(timeline: timeline).recorded?
  end

  test "it shows the first four companies made, as the home page lists them, and never one made later" do
    older = [ "Delta SA", "Cuarzo SRL" ].each_with_index.map { |name, index| Organization.create!(name: name, created_at: (2 - index).days.ago) }
    Organization.create!(name: "Alfa de Prueba", created_at: 1.day.from_now)

    assert_equal [ *older, organizations(:aldea), organizations(:bosque) ].map(&:name).sort, @video.organizations.map(&:name)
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
