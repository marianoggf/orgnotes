# What an audio or a video says, written out by ElevenLabs' speech-to-text (decision 134) and kept with the file
# itself, in its blob's metadata, so it goes wherever the file does: a draft, its card, each of its versions. A file
# is transcribed once, when the assistant is first given it; after that its transcript is read from the file.
class Transcript
  class Error < StandardError; end

  ENDPOINT = URI("https://api.elevenlabs.io/v1/speech-to-text")
  MODEL = "scribe_v3".freeze
  # A long recording takes a while: far longer than the minute Net::HTTP waits by default.
  WAIT = 10.minutes

  # Whether a file is one to listen to: an audio, or a video for what's said in it.
  def self.heard?(blob)
    blob.audio? || blob.video?
  end

  # What the file says as kept with it, or nil when it was never transcribed.
  def self.read(blob)
    blob.metadata["transcript"].presence
  end

  # What the file says, transcribing it now when it hasn't been. Empty when nothing is said in it.
  def self.of(blob)
    return blob.metadata["transcript"] if blob.metadata.key?("transcript")

    # The row is read again under a lock, since the file's analysis writes its own metadata there meanwhile.
    new(blob).text.tap { |text| blob.with_lock { blob.update!(metadata: blob.metadata.merge("transcript" => text)) } }
  end

  def initialize(blob)
    @blob = blob
  end

  def text
    response = @blob.open { |file| post(file) }
    raise Error, "ElevenLabs answered #{response.code}: #{response.body.to_s.first(300)}" unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body).fetch("text").to_s.squish
  rescue JSON::ParserError, KeyError, SocketError, SystemCallError, Timeout::Error, OpenSSL::SSL::SSLError => error
    raise Error, "ElevenLabs couldn't be reached or understood: #{error.class}"
  end

  private
    # The language is left for it to tell, since a voice note may be in any; no sounds like "(risas)" in the text.
    def post(file)
      request = Net::HTTP::Post.new(ENDPOINT)
      request["xi-api-key"] = key
      request.set_form([
        [ "model_id", MODEL ], [ "tag_audio_events", "false" ],
        [ "file", file, { filename: @blob.filename.to_s, content_type: @blob.content_type } ]
      ], "multipart/form-data")
      Net::HTTP.start(ENDPOINT.host, ENDPOINT.port, use_ssl: true, read_timeout: WAIT.to_i, write_timeout: WAIT.to_i) { |http| http.request(request) }
    end

    def key
      Rails.application.credentials.dig(:elevenlabs, :api_key).presence || raise(Error, "Transcribing needs elevenlabs.api_key in the credentials")
    end
end
