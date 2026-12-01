# The introductory video on the welcome of the frequent questions (decision 69). It isn't a video file: its picture is
# HTML and CSS, mostly the questions' own animated demos, played one scene after the other under a narrating voice,
# so a change to the app changes the video with it.
#
# What the voice says is in the locale (faqs.show.video.scenes), a title and a "says" for each scene. The voice is
# recorded once with ElevenLabs (elevenlabs.api_key in the credentials) by `bin/rails intro_video:record`, which
# writes the audio and, beside it, when every word is said (the timeline). The scenes hang their moves on those
# words (IntroVideo::Scene#at), so a new recording needs no retiming. The page only shows the video while the
# recording says what the locale says.
class IntroVideo
  AUDIO = Rails.root.join("app/assets/audio/intro_video.mp3")
  TIMELINE = Rails.root.join("config/intro_video.json")
  # "Cozzetti", a voice of Mariano's own ElevenLabs account, on the model it sounds best with.
  VOICE = "QU8mpYJTNy1gqtUXAbjo"
  MODEL = "eleven_v4"
  # The audio comes as an MP3 of 128 kbps, so its size says how long it is.
  FORMAT = "mp3_44100_128"
  BYTES_A_SECOND = 16_000
  # The video never runs longer than this many seconds.
  LONGEST = 90

  def initialize(audio: AUDIO, timeline: TIMELINE)
    @audio, @timeline = audio, timeline
  end

  # What each scene says and its title, by the scene's key, in the order they play.
  def script
    I18n.t("faqs.show.video.scenes")
  end

  # Whether the recording says what the locale says now: false after a sentence changed and before recording again.
  def recorded?
    timeline.present? && timeline["scenes"].map { |scene| [ scene["key"], scene["says"] ] } == script.map { |key, scene| [ key.to_s, scene[:says] ] }
  end

  def scenes
    recorded = timeline["scenes"]
    recorded.each_with_index.map do |scene, index|
      finish = recorded.dig(index + 1, "start") || length
      Scene.new(key: scene["key"], title: script.dig(scene["key"].to_sym, :title), says: scene["says"], start: scene["start"],
        length: (finish - scene["start"]).round(3), words: scene["words"])
    end
  end

  # How long the whole video is, in seconds.
  def length
    timeline["length"]
  end

  # Speaks the script and keeps the audio and its timeline. All of it in one request, so the voice reads it as one
  # text, with a pause between scenes.
  def record
    text = script.values.pluck(:says).join("\n\n")
    answer = speak(text)
    audio = Base64.decode64(answer.fetch("audio_base64"))
    starts, ends = answer.fetch("alignment").values_at("character_start_times_seconds", "character_end_times_seconds")
    raise "ElevenLabs timed #{starts.size} characters of the #{text.size} sent" unless starts.size == text.size

    @audio.dirname.mkpath
    @audio.binwrite(audio)
    @timeline.write(document(starts, ends, (audio.bytesize.to_f / BYTES_A_SECOND).round(3)))
    @recorded = nil
  end

  private
    def timeline
      @recorded ||= (JSON.parse(@timeline.read) if @timeline.exist?)
    end

    # The timeline as it is kept: a scene starts halfway through the pause before it, and each of its words is
    # [ the word as Scene#at looks for it, its start, its end ]. One word a line, so a new recording reads as a diff.
    def document(starts, ends, length)
      offset = 0
      scenes = script.map do |key, scene|
        words = scene[:says].to_enum(:scan, /\S+/).map do
          match = Regexp.last_match
          [ Scene.plain(match[0]), starts[offset + match.begin(0)].round(3), ends[offset + match.end(0) - 1].round(3) ]
        end
        offset += scene[:says].size + 2
        { key: key.to_s, says: scene[:says], words: words }
      end
      scenes.each_cons(2) { |before, after| after[:start] = ((before[:words].last[2] + after[:words].first[1]) / 2).round(3) }
      scenes.first[:start] = 0.0

      blocks = scenes.map do |scene|
        words = scene[:words].map { |word| "        #{word.to_json}" }.join(",\n")
        "    {\n      \"key\": #{scene[:key].to_json},\n      \"says\": #{scene[:says].to_json},\n      \"start\": #{scene[:start]},\n      \"words\": [\n#{words}\n      ]\n    }"
      end
      "{\n  \"voice\": #{VOICE.to_json},\n  \"model\": #{MODEL.to_json},\n  \"length\": #{length},\n  \"scenes\": [\n#{blocks.join(",\n")}\n  ]\n}\n"
    end

    # ElevenLabs' answer for the text: the audio in Base64 and when each of its characters is said.
    def speak(text)
      key = Rails.application.credentials.dig(:elevenlabs, :api_key)
      raise "Recording needs elevenlabs.api_key in the credentials" if key.blank?

      response = Net::HTTP.post(URI("https://api.elevenlabs.io/v1/text-to-speech/#{VOICE}/with-timestamps?output_format=#{FORMAT}"),
        { text: text, model_id: MODEL }.to_json, "xi-api-key" => key, "Content-Type" => "application/json")
      raise "ElevenLabs answered #{response.code}: #{response.body.truncate(300)}" unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body)
    end
end
