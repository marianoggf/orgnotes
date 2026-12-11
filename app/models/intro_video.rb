# The introductory video on the welcome of the frequent questions (decision 71). It isn't a video file: its picture is
# HTML and CSS, mostly the questions' own animated demos, played one scene after the other under a narrating voice,
# so a change to the app changes the video with it. The same way, the question about Claude has two videos: how to
# install Affari Ferrari in Claude, and how to use it there (decision 83). Each is one of VIDEOS, by its name.
#
# What the voice says is in the locale (VIDEOS' script), a title and a "says" for each scene. The voice is
# recorded once with ElevenLabs (elevenlabs.api_key in the credentials) by `bin/rails intro_video:record[name]`, which
# keeps the voice, when every word is said (the timeline), and the audio the page plays: the voice over quiet music,
# mixed with ffmpeg. The scenes hang their moves on those words (IntroVideo::Scene#at), and a demo gets to each of
# its steps at one of them (CUES), so a new recording needs no retiming. The page only shows the video while the recording says what the locale says.
class IntroVideo
  # The videos, by name: where their scenes are in the locale, the music under their voice, and the folder of their
  # scenes' views (a scene with no view there is the demo of the question with its key, in faqs/answers). The
  # music is a track from Pixabay, played over and over for as long as the video: the welcome's is quiet, lift
  # music; Claude's two share one with a pulse, electronic.
  VIDEOS = {
    "intro" => { script: "faqs.show.video.scenes", music: "lib/intro_video/music.mp3", views: "faqs/intro_video" },
    "claude_install" => { script: "faqs.show.questions.claude.install.scenes", music: "lib/claude_video/music.mp3", views: "faqs/claude_video" },
    "claude_use" => { script: "faqs.show.questions.claude.use.scenes", music: "lib/claude_video/music.mp3", views: "faqs/claude_video" }
  }.freeze
  # How loud the music plays, of 1, while the voice is silent. Under the voice it gives way to about a tenth of
  # that (the ducking in #mix), and comes back up over a second or so of silence: at one low volume all along, a
  # long pause sounded as if the audio had cut out.
  MUSIC_VOLUME = 0.2
  # "Cozzetti", a voice of Mariano's own ElevenLabs account, on the model it sounds best with.
  VOICE = "QU8mpYJTNy1gqtUXAbjo"
  MODEL = "eleven_v4"
  # The audio comes as an MP3 of 128 kbps, so its size says how long it is.
  FORMAT = "mp3_44100_128"
  BYTES_A_SECOND = 16_000
  # How long the voice stops where one scene fades into the next: the fade out and the fade in (--fade in the
  # stylesheet), one after the other.
  BREATH = 1.2
  # The seconds a scene is in the picture before its voice starts, and the seconds it stays after its voice ends:
  # silence put in the voice too. The home page is looked at before it is spoken of, the app's answer that ends the
  # first scene is read, the one who got the idea says what he thinks of it once the voice is done, and the video
  # ends on its thanks. In Claude's, what Claude asks once "+ Crear tarjeta nueva" is picked is read.
  WAITS = { "home" => 0.5 }
  LINGERS = { "intro" => 3.5, "feedback" => 2.5, "closing" => 7.9, "claude_ready" => 2.5, "claude_related" => 2, "claude_question" => 3 }
  # How deep in the app the page a scene shows is, where the scene starts and where it ends, as the app's pages say
  # it (data-depth, decision 32): the list of companies 0, a company 1, a card 2, the form of a card that is there 3.
  # A scene with none shows no page.
  DEPTHS = { "home" => [ 0, 0 ], "cards" => [ 1, 2 ], "assistant" => [ 2, 2 ], "edit" => [ 2, 2 ], "search" => [ 1, 1 ], "widget" => [ 1, 1 ], "feedback" => [ 1, nil ] }
  # When a scene's demo gets to each step of its loop: the word at which (as IntroVideo::Scene#at reads it) the
  # demo is that far into its loop, in percent, as its keyframes count it. Between two of them the demo runs evenly,
  # or waits when both say the same; after the last it stands still. So the demo follows the voice, however long
  # the voice takes: a card is added when the voice says to add one. A demo whose keyframes change needs its
  # percents here changed with them.
  CUES = {
    # The company's page waits while the voice says what a card is. Then its three dots, pressed (5.5) as it says
    # "cada vez que quieras agregar más información", their menu open while it says "tocás en Agregar tarjeta", and
    # Agregar tarjeta pressed (9) as it ends, the title (16 to
    # 25), which saves the draft (28), a text (29.5 to 42), a person (45.5 to 50), the person dragged above the text
    # (67 to 82), "Guardada" lit (84), and Publicar (89), which opens the card, published (91).
    "cards" => { "" => 0, "agregar" => 4, "información#3" => 5.5, "agregar#2+0.4" => 9, "agregar#2+1.1" => 13.2, "título-0.4" => 15.5, "título" => 16,
      "título+1.3" => 25, "título+1.7" => 28, "texto" => 29.5, "texto+0.4" => 34, "lista$" => 42, "personas" => 45.5,
      "personas+0.5" => 50, "fechas" => 62, "fechas+0.3" => 65, "fechas+0.5" => 67, "fotos$" => 78, "guarda-0.1" => 82,
      "guarda" => 84, "nadie" => 85, "tocás#2" => 86, "publicar" => 89, "publicar+0.3" => 91, "publicar+0.7" => 93, "$" => 96 },
    # The instruction is typed while the voice says what can be asked (4.5 to 10), a PDF shows (10) and is dragged to
    # the field while the voice says to summarize a document (10.6 to 16.5) and dropped on "adjunto" (17.5), the
    # instruction is sent (20), the assistant writes (24.5 to 44), a task is ticked (60) and another typed by hand
    # (65 to 76), and it saves itself (82.5).
    "assistant" => { "" => 0, "decís-0.5" => 4, "decís" => 4.5, "algo" => 10, "algo$" => 10.6, "documento$" => 16.5, "adjunto$" => 17.5,
      "persona$" => 20, "escribe" => 24.5, "vos#2$" => 36,
      "cualquiera" => 46, "editás-0.5" => 56.5, "editás" => 60, "editás+0.5" => 65, "corrija" => 76, "$" => 84 },
    # The three dots are pressed (5), their menu opens, Editar is pressed (10) and the form slides in (13), the text is picked (18 to 22) and written again (22 to
    # 30), and the form says it saved (33). Back on the card (44 to 47), the clock is pressed (54), the history
    # opens (57), and the pointer goes to the version before (70), whose text lights up (75).
    "edit" => { "" => 0, "editar-1.3" => 4, "editar-1" => 5, "editar-0.5" => 8, "editar" => 10, "editar+0.4" => 13, "seguro-0.2" => 18, "seguro+0.1" => 20,
      "seguro+0.4" => 22, "siempre+0.1" => 30, "estar" => 40, "historial" => 44, "historial+0.35" => 47, "tarjeta#2-0.15" => 52,
      "tarjeta#2" => 54, "tarjeta#2+0.4" => 57, "antes-0.3" => 68, "antes" => 70, "antes+0.6" => 75, "$" => 90 },
    # The list waits while the voice says why to search. The question is typed as the voice says it (6 to 24) and
    # sent (28), and the cards found show (44) and stay until the microphone is pressed, at "por ejemplo": there the demo goes to
    # the end of its loop, the box empty over the whole list (88 to 96), and the scene's own moves take over.
    "search" => { "" => 0, "escribí-0.6" => 4, "escribí" => 5, "che" => 6, "catastro$" => 24, "catastro$+0.2" => 28, "trae+0.6" => 44,
      "trae+1.4" => 50, "ejemplo-0.1" => 87, "ejemplo+0.15" => 96 },
    # The round button is pressed (5.5) and the panel opens, the question is typed as the voice says it (12 to 28)
    # and sent (32), the dots show (35 to 50) and the answer comes (51.5). The panel stays open.
    "widget" => { "" => 0, "tocá-0.6" => 4.5, "tocá" => 5.5, "tocá+0.6" => 9, "preguntale" => 11, "qué#2" => 12, "paso$" => 28,
      "paso$+0.4" => 32, "paso$+0.8" => 35, "resumen-0.3" => 50, "resumen" => 51.5, "$" => 70 },
    # Contanos is pressed (6) and its modal opens, an idea is typed (14 to 36) and sent (45), and the modal says
    # thanks (59) before the voice says who it gets to. It stays on the thanks.
    "feedback" => { "" => 0, "contanos-0.4" => 3, "tocalo" => 6, "escribí-0.15" => 10, "escribí" => 14, "mandalo-0.1" => 36, "mandalo+0.2" => 45,
      "mandalo+0.5" => 47, "mandalo+1.1" => 59, "$" => 75 }
  }

  # The scenes whose picture goes on from the one before: the scene before cuts to it with no fade, as if both were
  # one. The owner, by his bin when the idea's scene ends, is where the last scene starts.
  JOINS = %w[ closing ].freeze

  # How many companies the video shows: the family's four, and four they will stay for a long time (decision 76).
  COMPANIES = 4

  attr_reader :name

  # What the page plays, the voice over the music, is the asset <name>_video.mp3. What it is mixed from stays out of
  # the assets, so neither is served alone: the voice as ElevenLabs spoke it, and the music.
  def initialize(name = "intro", audio: nil, timeline: nil, spoken: nil)
    @name = name.to_s
    @settings = VIDEOS.fetch(@name)
    @audio = audio || Rails.root.join("app/assets/audio/#{asset}")
    @timeline = timeline || Rails.root.join("config/#{@name}_video.json")
    @spoken = spoken || Rails.root.join("lib/#{@name}_video/voice.mp3")
  end

  # The audio the page plays, as the assets name it.
  def asset
    "#{name}_video.mp3"
  end

  def music
    Rails.root.join(@settings[:music])
  end

  # Where its scenes' own views are.
  def views
    @settings[:views]
  end

  def audio_path
    @audio
  end

  def spoken_path
    @spoken
  end

  # The companies the video shows, as the home page lists them: the first four made, so one made later (a test
  # company, or a new one) never turns up in it.
  def organizations
    Organization.where(id: Organization.order(:created_at, :id).limit(COMPANIES).select(:id)).alphabetically.with_attached_logo
  end

  # What each scene says and its title, by the scene's key, in the order they play.
  def script
    I18n.t(@settings[:script])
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
        length: (finish - scene["start"]).round(3), words: scene["words"], cues: CUES[scene["key"]],
        enters: (slide(recorded[index - 1]["key"], scene["key"]) if index > 0), leaves: slide(scene["key"], recorded.dig(index + 1, "key")))
    end
  end

  # How long the whole video is, in seconds.
  def length
    timeline["length"]
  end

  # Speaks the script, keeps the voice and its timeline, and mixes the audio. All of it in one request, so the voice
  # reads it as one text, with a pause between scenes.
  def record
    text = script.values.pluck(:says).join("\n\n")
    answer = speak(text)
    voice = Base64.decode64(answer.fetch("audio_base64"))
    starts, ends = answer.fetch("alignment").values_at("character_start_times_seconds", "character_end_times_seconds")
    raise "ElevenLabs timed #{starts.size} characters of the #{text.size} sent" unless starts.size == text.size

    @spoken.dirname.mkpath
    @spoken.binwrite(voice)
    scenes = timed(starts, ends)
    breathe(scenes)
    @timeline.write(document(scenes, (@spoken.size.to_f / BYTES_A_SECOND).round(3)))
    @recorded = nil
    mix
  end

  # Puts the music under the voice and keeps it as the audio the page plays, as long as the voice and in its format.
  # The voice is brought to -16 LUFS; the music fades in, gives way while the voice speaks and fades out with it.
  # Run alone (`bin/rails intro_video:mix[name]`) after changing the music or how loud it is: the voice isn't spoken again.
  def mix
    graph = [
      "[0:a]loudnorm=I=-16:TP=-1.5:LRA=11,aresample=44100,aformat=sample_rates=44100:channel_layouts=stereo,asplit[voice][key]",
      "[1:a]aformat=sample_rates=44100:channel_layouts=stereo,atrim=0:#{length},volume=#{MUSIC_VOLUME}," \
        "afade=t=in:d=2.5,afade=t=out:st=#{(length - 4).round(3)}:d=4[music]",
      "[music][key]sidechaincompress=threshold=0.02:ratio=6:attack=80:release=800[under]",
      "[voice][under]amix=inputs=2:duration=first:normalize=0,alimiter=limit=0.95[audio]"
    ].join(";")

    @audio.dirname.mkpath
    mixed = system("ffmpeg", "-y", "-loglevel", "error", "-i", @spoken.to_s, "-stream_loop", "-1", "-i", music.to_s, "-filter_complex", graph,
      "-map", "[audio]", "-t", length.to_s, "-c:a", "libmp3lame", "-b:a", "128k", "-ar", "44100", @audio.to_s)
    raise "Mixing the voice and the music needs ffmpeg (brew install ffmpeg)" if mixed.nil?
    raise "ffmpeg couldn't mix #{@spoken} and #{music}" unless mixed
  end

  private
    def timeline
      @recorded ||= (JSON.parse(@timeline.read) if @timeline.exist?)
    end

    # Which way the picture slides from a scene to the next, as the app does between its pages: "in" to a deeper page,
    # "out" back to a shallower one. Nothing between pages as deep, or when one of the two shows no page.
    def slide(from, to)
      left, entered = DEPTHS.dig(from, 1), DEPTHS.dig(to, 0)
      return if left.nil? || entered.nil? || left == entered

      entered > left ? "in" : "out"
    end

    # The scenes as the voice said them: a scene starts halfway through the pause before it, and each of its words
    # is [ the word as Scene#at looks for it, its start, its end ].
    def timed(starts, ends)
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
      scenes
    end

    # The silences between scenes. Where one fades into the next the voice stops for BREATH seconds, a breath, and
    # the scene that fades in starts halfway through them. The scene before may stay after its voice (LINGERS), the
    # last one too, and the next may wait before its own (WAITS). Every word after a silence is said that much
    # later. A silence goes where the voice is quiet between the two scenes (#quiet), and the next scene starts
    # from there: the times ElevenLabs gives run late, and halfway between two of them can be inside a word.
    def breathe(scenes)
      silences = scenes.each_cons(2).to_h do |before, after|
        fade = slide(before[:key], after[:key]) ? 0 : BREATH
        stays = LINGERS.fetch(before[:key], 0)
        [ after[:key], { between: [ before[:words].last[2], after[:words].first[1] ], lasts: (stays + fade + WAITS.fetch(after[:key], 0)).round(3),
          starts: stays + fade / 2 } ]
      end.select { |_, silence| silence[:lasts] > 0 }
      tail = LINGERS.fetch(scenes.last[:key], 0)
      return if silences.empty? && tail.zero?

      silences.each_value { |silence| silence[:at] = quiet(*silence[:between]) }
      cuts = silences.values.map { |silence| silence.values_at(:at, :lasts) }
      cuts << [ (@spoken.size.to_f / BYTES_A_SECOND - 0.05).round(3), tail ] if tail > 0
      pause(cuts)
      later = 0
      scenes.each do |scene|
        silence = silences[scene[:key]]
        scene[:start] = ((silence ? silence[:at] + silence[:starts] : scene[:start]) + later).round(3)
        later += silence[:lasts] if silence
        scene[:words].each { |word| word[1], word[2] = (word[1] + later).round(3), (word[2] + later).round(3) }
      end
    end

    # The second of the voice in the middle of its longest quiet stretch around the pause between two words, the
    # first said to end at from and the next to start at to: where silence can go without cutting either. Quiet is
    # within 12 dB of the quietest fiftieth of a second there.
    def quiet(from, to)
      first, rate, window = [ from - 0.6, 0 ].max, 8000, 160
      heard = IO.popen([ "ffmpeg", "-loglevel", "error", "-ss", first.to_s, "-t", (to + 0.3 - first).to_s, "-i", @spoken.to_s, "-ac", "1",
        "-ar", rate.to_s, "-f", "s16le", "-" ], &:read).unpack("s<*")
      raise "ffmpeg couldn't read #{@spoken} to find where to pause it" if heard.empty?

      loud = heard.each_slice(window).map { |samples| Math.sqrt(samples.sum { |sample| sample * sample }.fdiv(samples.size)) }
      floor = [ loud.min * 4, 30 ].max
      stretch = loud.each_index.chunk_while { |one, other| (loud[one] <= floor) == (loud[other] <= floor) }
        .select { |windows| loud[windows.first] <= floor }.max_by(&:size)
      (first + (stretch.first + stretch.last + 1) / 2.0 * window / rate).round(3)
    end

    # Puts silence in the voice: each of cuts is [ the second of the voice it goes at, how many seconds of it ].
    def pause(cuts)
      parts = [ [ 0 ], *cuts, [ nil ] ].each_cons(2).each_with_index.map do |((from, _), (to, silence)), index|
        "[v#{index}]atrim=start=#{from}#{":end=#{to}" if to},asetpts=PTS-STARTPTS#{",apad=pad_dur=#{silence}" if to}[p#{index}]"
      end
      graph = "[0:a]asplit=#{parts.size}#{parts.size.times.map { |index| "[v#{index}]" }.join};#{parts.join(";")};" \
        "#{parts.size.times.map { |index| "[p#{index}]" }.join}concat=n=#{parts.size}:v=0:a=1[voice]"
      paused = @spoken.sub_ext(".paused.mp3")
      done = system("ffmpeg", "-y", "-loglevel", "error", "-i", @spoken.to_s, "-filter_complex", graph, "-map", "[voice]",
        "-c:a", "libmp3lame", "-b:a", "128k", "-ar", "44100", "-write_xing", "0", paused.to_s)
      raise "Putting the pauses in the voice needs ffmpeg (brew install ffmpeg)" if done.nil?
      raise "ffmpeg couldn't put the pauses in #{@spoken}" unless done

      paused.rename(@spoken)
    end

    # The timeline as it is kept. One word a line, so a new recording reads as a diff.
    def document(scenes, length)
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

      # Speaking five minutes can take longer than the minute Net::HTTP waits by default.
      uri = URI("https://api.elevenlabs.io/v1/text-to-speech/#{VOICE}/with-timestamps?output_format=#{FORMAT}")
      response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, read_timeout: 300) do |http|
        http.post(uri.request_uri, { text: text, model_id: MODEL }.to_json, "xi-api-key" => key, "Content-Type" => "application/json")
      end
      raise "ElevenLabs answered #{response.code}: #{response.body.truncate(300)}" unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body)
    end
end
