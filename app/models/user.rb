# Someone who signs in with Google. Everyone has the same permissions; only the allowed emails get in
# (config.x.allowed_emails). The name and email are Google's; the picture is their own, initials until they upload one.
class User < ApplicationRecord
  has_many :sessions, dependent: :destroy
  has_many :feedbacks, dependent: :destroy
  has_many :conversations, class_name: "Assistant::Conversation", dependent: :destroy
  has_many :shares, dependent: :destroy
  # The cards they made, in the app or from the connector. The unpublished ones go with them, since nobody else could ever see them;
  # the published ones stay, without a creator.
  before_destroy { created_topics.where(published: false).destroy_all }
  has_many :created_topics, class_name: "Topic", foreign_key: :creator_id, inverse_of: :creator, dependent: :nullify
  has_many :topic_versions, class_name: "Topic::Version", dependent: :nullify
  has_many :topic_activities, class_name: "Topic::Activity", dependent: :nullify
  has_many :topic_animations, class_name: "Topic::Animation", dependent: :destroy
  has_one_attached :avatar do |avatar|
    avatar.variant :display, resize_to_limit: [ 400, 400 ], format: :webp
  end
  # Four numbers, chosen the first time they come in and asked for after Google and after 20 minutes without use
  # (decision 77). Only its hash is kept. Not one that's guessed in the first tries: the same number four times, or
  # four in a row up or down.
  has_secure_password :pin, validations: false
  EASY_PINS = ("0".."9").map { |digit| digit * 4 } +
    (0..6).flat_map { |start| [ (start..start + 3).to_a.join, (start..start + 3).to_a.reverse.join ] }

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email, presence: true, uniqueness: true
  validates :pin, format: { with: /\A\d{4}\z/ }, confirmation: true, allow_nil: true
  validates :pin, exclusion: { in: EASY_PINS }, allow_nil: true

  # What the app calls them where a name goes beside something they did: the first word of Google's name.
  def first_name
    name.split.first
  end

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

  # A forgotten PIN is erased by Mariano, from the console: `User.find_by(email: "…").forget_pin`. Their sessions end
  # with it, so a new one is only chosen after signing in with Google again.
  def forget_pin
    transaction do
      update!(pin_digest: nil)
      sessions.destroy_all
    end
  end
end
