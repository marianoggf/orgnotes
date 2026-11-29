# Someone who signs in with Google. Everyone has the same permissions; only the allowed emails get in
# (config.x.allowed_emails). The name and email are Google's; the picture is their own, initials until they upload one.
class User < ApplicationRecord
  has_many :sessions, dependent: :destroy
  has_many :feedbacks, dependent: :destroy
  has_many :conversations, class_name: "Assistant::Conversation", dependent: :destroy
  # The cards they made from the connector. The unpublished ones go with them, since nobody else could ever see them;
  # the published ones stay, without a creator.
  before_destroy { created_topics.where(published: false).destroy_all }
  has_many :created_topics, class_name: "Topic", foreign_key: :creator_id, inverse_of: :creator, dependent: :nullify
  has_one_attached :avatar
  # How the company pages look to them, picked from the avatar menu: the light one, or Nocturo, a night sky.
  enum :theme, { classic: "classic", nocturo: "nocturo" }, default: "classic", validate: true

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
