ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

OmniAuth.config.test_mode = true

# Tests never reach Linear, Claude, ElevenLabs or R2, even with the real credentials around: a test fakes them
# (with_linear_filing, with_claude_answering, claude_answers, with_transcribing), sends the backup to a folder, or
# the call fails.
Linear.prepend(Module.new { private def credentials = nil })
Backup::Offsite.prepend(Module.new { private def r2 = {}; private def secrets = {} })
Anthropic::Client.singleton_class.include(Module.new { def new(**) = raise("A test called Claude without faking it") })
Transcript.prepend(Module.new { private def post(_file) = raise("A test called ElevenLabs without faking it") })

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # What Google sends back when someone signs in.
    def google_auth(email:, name: "Mariano Gonzalez", verified: true)
      OmniAuth::AuthHash.new(
        provider: "google_oauth2", uid: "1234",
        info: { email: email, name: name },
        extra: { raw_info: { email_verified: verified } }
      )
    end
  end
end

# Stands in for the Claude client in tests: hands back the given responses in order (or raises them) and keeps the
# requests. The suite never calls the API.
class FakeClaude
  attr_reader :requests

  def initialize(responses)
    @responses = responses
    @requests = []
  end

  def beta = self
  def messages = self

  def create(**params)
    @requests << params
    response = @responses.shift
    response.is_a?(Exception) ? raise(response) : response
  end
end

module ActiveSupport
  class TestCase
    # Makes `conversation` talk to a FakeClaude with these responses.
    def claude_answers(conversation, *responses)
      FakeClaude.new(responses).tap { |fake| conversation.define_singleton_method(:client) { fake } }
    end

    # Makes every Claude client made inside the block a FakeClaude with these responses, for code that makes its
    # own client in a request.
    def with_claude_answering(*responses)
      fake = FakeClaude.new(responses)
      Anthropic::Client.define_singleton_method(:new) { |**| fake }
      yield fake
    ensure
      Anthropic::Client.singleton_class.remove_method(:new)
    end

    # Makes Linear file every issue made inside the block and answer with `url` (or raise it, when it's an error),
    # and keep every file given to it. `filed`, when given, gets each issue's input.
    def with_linear_filing(url, filed: nil)
      linear = Linear.new
      linear.define_singleton_method(:configured?) { true }
      linear.define_singleton_method(:file) { |**input| filed&.push(input); url.is_a?(Exception) ? raise(url) : url }
      linear.define_singleton_method(:upload) { |_data, filename:, **| "https://uploads.linear.app/#{filename}" }
      Linear.define_singleton_method(:new) { linear }
      yield
    ensure
      Linear.singleton_class.remove_method(:new)
    end

    # Gives AiModel a file of its own for the block, so tests that pick a model don't share tmp/ai-model-test.txt,
    # and picks `name` in it when given.
    def with_ai_model(name = nil)
      Dir.mktmpdir do |dir|
        AiModel.define_singleton_method(:file) { Pathname(dir).join("ai-model.txt") }
        AiModel.pick(name) if name
        yield
      ensure
        AiModel.singleton_class.remove_method(:file)
      end
    end

    # Makes Piper say every sentence inside the block as a WAV of silence a tenth of a second per word (or raise
    # `error`), and keeps the sentences.
    def with_piper_saying(error: nil)
      said, given = [], []
      piper = Topic::Animation::Voice.method(:speak)
      Topic::Animation::Voice.define_singleton_method(:speak) do |sentence, within: nil|
        raise error if error

        said << sentence
        given << within
        samples = "\0".b * (2205 * 2 * sentence.split.size)
        [ "RIFF", 36 + samples.bytesize, "WAVE", "fmt ", 16, 1, 1, 22_050, 44_100, 2, 16, "data", samples.bytesize ].pack("a4Va4a4VvvVVvva4V") + samples
      end
      yield said, given
    ensure
      Topic::Animation::Voice.define_singleton_method(:speak, piper)
    end

    # Makes every recording transcribed inside the block say `text` (or raise it, when it's an error), and keeps the
    # names of the files that were transcribed.
    def with_transcribing(text)
      heard = []
      real = Transcript.instance_method(:text)
      Transcript.define_method(:text) do
        heard << @blob.filename.to_s
        text.is_a?(Exception) ? raise(text) : text
      end
      yield heard
    ensure
      Transcript.define_method(:text, real)
    end

    # A file from test/fixtures/files, stored: what a share or a message keeps.
    def stored(name, content_type = nil)
      ActiveStorage::Blob.create_and_upload!(io: file_fixture(name).open, filename: name, content_type: content_type)
    end

    def claude_message(stop_reason, *content)
      Anthropic::Beta::BetaMessage.new(
        id: "msg_test", type: :message, role: :assistant, model: "claude-haiku-5-5", content: content,
        stop_reason: stop_reason, stop_sequence: nil, usage: { input_tokens: 1, output_tokens: 1 }
      )
    end
  end
end

class ActionDispatch::IntegrationTest
  # Signs in through the Google callback, the only way in, and then types the PIN (every fixture user's is 7391), so
  # the session is open and the response is the redirect back. A fixture user's email is let in for it, so a test can
  # be someone else than the one allowed email. With pin: false it stops at Google, with the session locked.
  def sign_in_as(user, pin: "7391")
    allowed = Rails.configuration.x.allowed_emails
    Rails.configuration.x.allowed_emails = allowed | [ user.email ]
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth(email: user.email, name: user.name)
    get omniauth_callback_path(:google_oauth2)
    post unlock_path, params: { pin: pin } if pin
  ensure
    Rails.configuration.x.allowed_emails = allowed
  end
end
