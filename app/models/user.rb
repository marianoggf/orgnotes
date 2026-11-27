# Someone who signs in with Google. Everyone has the same permissions; only the allowed emails get in
# (config.x.allowed_emails). The name and email are Google's; the picture is their own, initials until they upload one.
# With the AI off (`ai_enabled`, from their menu), their searches and the assistant answer that it's off instead of
# calling Claude, so trying things out spends nothing.
class User < ApplicationRecord
  has_many :sessions, dependent: :destroy
  has_many :conversations, class_name: "Assistant::Conversation", dependent: :destroy
  has_one_attached :avatar

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email, presence: true, uniqueness: true

  def self.allowed?(email)
    Rails.configuration.x.allowed_emails.include?(email.to_s.strip.downcase)
  end

  # The user for an OmniAuth sign-in, made on their first one. Nil when the email isn't allowed, or when
  # Google says it isn't verified.
  def self.from_omniauth(auth)
    email = auth.info.email.to_s
    return unless allowed?(email)
    return if auth.provider == "google_oauth2" && !auth.extra&.raw_info&.email_verified

    find_or_initialize_by(email: email).tap do |user|
      user.update!(name: auth.info.name.presence || user.name.presence || email.split("@").first)
    end
  end
end
