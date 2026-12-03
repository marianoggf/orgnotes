require "open3"

# The voice of a card's video (decision 87): each scene's sentence said by Piper, a voice that runs on the server
# itself, free and with no outside service, as Daniela, an Argentine voice (config.x.piper: the program and the voice
# file). Piper doesn't say when each word is said, so the scenes hang their moves on their own start and length.
# The sentences are joined into one WAV, with a moment of silence before each and a longer one after, the clock the
# video plays to; the music goes on apart, in the browser.
class Topic::Animation::Voice
  class Error < StandardError; end

  # Seconds of silence before each scene's sentence, and after it, while its scene fades into the next.
  BEFORE = 0.4
  AFTER = 0.9
  # Seconds Piper may take to say one sentence: many times what the longest one takes on the server.
  SENTENCE = 90

  Audio = Data.define(:wav, :timings)

  # The sentences said one after the other: the WAV and each scene's [start, length] in seconds. All of it `by` a
  # time, when one is given: each sentence gets what's left until then, SENTENCE at most.
  def self.record(sentences, by: nil)
    clips = sentences.map do |sentence|
      left = by ? by - Time.current : SENTENCE
      raise Error, "No time left for the voice" unless left.positive?

      Wav.new(speak(sentence, within: [ left, SENTENCE ].min))
    end
    format = clips.first or raise Error, "There's nothing to say"
    timings, start = [], 0.0
    pcm = clips.map do |clip|
      raise Error, "Piper changed its format between sentences" unless clip.format == format.format

      length = BEFORE + clip.seconds + AFTER
      timings << [ start.round(3), length.round(3) ]
      start += length
      format.silence(BEFORE) + clip.samples + format.silence(AFTER)
    end
    Audio.new(wav: format.with(pcm.join), timings: timings)
  end

  # One sentence as Piper says it, a WAV, `within` so many seconds: a Piper that takes longer is killed.
  def self.speak(sentence, within: SENTENCE)
    piper = Rails.configuration.x.piper
    raise Error, "Piper isn't set up (config.x.piper)" unless piper[:bin].present? && piper[:voice].present?

    Tempfile.create([ "voice", ".wav" ]) do |file|
      error, status = run([ piper[:bin], "--model", piper[:voice], "--output_file", file.path ], sentence, within)
      raise Error, "Piper failed: #{error.lines.last}" unless status.success?

      File.binread(file.path)
    end
  rescue Errno::ENOENT
    raise Error, "Piper isn't installed at #{piper[:bin]}"
  end

  # Runs `command` with `input`: what it wrote as errors and how it ended. Killed after `seconds`, a voice error.
  def self.run(command, input, seconds)
    Open3.popen3(*command) do |stdin, stdout, stderr, waiting|
      reading = [ stdout, stderr ].map { |stream| Thread.new { stream.read } }
      stdin.write(input)
      stdin.close
      unless waiting.join(seconds)
        Process.kill("KILL", waiting.pid)
        reading.each { |thread| thread.join(1) }
        raise Error, "Piper took more than #{seconds.round} seconds"
      end
      [ reading.last.value, waiting.value ]
    rescue Errno::EPIPE
      [ reading.last.value, waiting.value ]
    end
  end
  private_class_method :run

  # A WAV file: its format (the fmt chunk) and its samples (the data chunk).
  class Wav
    attr_reader :format, :samples

    def initialize(bytes)
      raise Error, "Piper didn't give a WAV" unless bytes.start_with?("RIFF") && bytes[8, 4] == "WAVE"

      offset = 12
      while offset + 8 <= bytes.bytesize
        id, size = bytes[offset, 4], bytes[offset + 4, 4].unpack1("V")
        @format = bytes[offset + 8, size] if id == "fmt "
        @samples = bytes[offset + 8, size] if id == "data"
        offset += 8 + size + size % 2
      end
      raise Error, "Piper's WAV has no sound" unless @format && @samples
    end

    def bytes_per_second
      @format[8, 4].unpack1("V")
    end

    def block_align
      @format[12, 2].unpack1("v")
    end

    def seconds
      samples.bytesize.fdiv(bytes_per_second)
    end

    def silence(seconds)
      "\0".b * ((seconds * bytes_per_second).round / block_align * block_align)
    end

    # A WAV of this format with other samples.
    def with(samples)
      [ "RIFF", 4 + 8 + @format.bytesize + 8 + samples.bytesize, "WAVE", "fmt ", @format.bytesize ].pack("a4Va4a4V") +
        @format + [ "data", samples.bytesize ].pack("a4V") + samples
    end
  end
end
