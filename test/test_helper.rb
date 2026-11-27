ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

OmniAuth.config.test_mode = true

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

class ActionDispatch::IntegrationTest
  # Signs in through the Google callback, the only way in.
  def sign_in_as(user)
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth(email: user.email, name: user.name)
    get omniauth_callback_path(:google_oauth2)
  end
end
