ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

OmniAuth.config.test_mode = true

# Tests never reach Linear, Claude or R2, even with the real credentials around: a test fakes them
# (with_linear_filing, with_claude_answering, claude_answers), sends the backup to a folder, or the call fails.
Linear.prepend(Module.new { private def credentials = nil })
Backup::Offsite.prepend(Module.new { private def r2 = {}; private def secrets = {} })
Anthropic::Client.singleton_class.include(Module.new { def new(**) = raise("A test called Claude without faking it") })
# Nor Google's Drive: a test fakes its answers (with_google_answering), or the call fails.
DriveBackup.prepend(Module.new { private def http(request) = (FakeGoogle.current or raise("A test called Google without faking it")).answer(request) })

# Stands in for Google in tests: answers each request with the next [status, body, headers] given (or raises it),
# and keeps the requests, with what an upload sent.
class FakeGoogle
  singleton_class.attr_accessor :current
  attr_reader :requests, :uploaded

  def initialize(answers)
    @answers = answers
    @requests = []
  end

  def answer(request)
    @requests << request
    @uploaded = request.body_stream.read if request.body_stream
    status, body, headers = @answers.shift || raise("Google got a request the test didn't expect: #{request.method} #{request.uri}")
    raise status if status.is_a?(Exception)

    Net::HTTPResponse::CODE_TO_OBJ[status.to_s].new("1.1", status.to_s, "").tap do |response|
      response.instance_variable_set(:@read, true)
      response.instance_variable_set(:@body, body.to_s)
      headers.to_h.each { |name, value| response[name] = value }
    end
  end
end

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

    # Makes Linear file every issue made inside the block and answer with `url` (or raise it, when it's an error).
    def with_linear_filing(url)
      linear = Linear.new
      linear.define_singleton_method(:configured?) { true }
      linear.define_singleton_method(:file) { |**| url.is_a?(Exception) ? raise(url) : url }
      Linear.define_singleton_method(:new) { linear }
      yield
    ensure
      Linear.singleton_class.remove_method(:new)
    end

    # Makes Google answer every request made inside the block with these answers, in order: [status, body, headers].
    def with_google_answering(*answers)
      FakeGoogle.current = FakeGoogle.new(answers)
      yield FakeGoogle.current
    ensure
      FakeGoogle.current = nil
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
