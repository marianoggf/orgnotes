# An app that connects to orgnotes in someone's name, Claude Code or claude.ai, registered by itself (RFC 7591) with
# the addresses to send the user back to. A confidential client gets a secret, shown once at registration; a public
# one ("none") has only PKCE.
class OAuth::Client < ApplicationRecord
  AUTH_METHODS = %w[ none client_secret_post client_secret_basic ].freeze
  GRANT_TYPES = %w[ authorization_code refresh_token ].freeze
  # Claude Code listens on this machine while the user signs in, so plain http is fine there.
  LOOPBACK = %w[ localhost 127.0.0.1 ::1 ].freeze

  has_many :codes, dependent: :delete_all
  has_many :tokens, dependent: :delete_all

  # How it authenticates at the token endpoint, as it asked when registering (RFC 7591's default when it didn't say).
  # Not kept: having a secret or not is what counts later.
  attribute :token_endpoint_auth_method, :string, default: "client_secret_basic"
  # The secret, only right after registering.
  attr_reader :secret

  validates :uid, :name, presence: true
  validates :token_endpoint_auth_method, inclusion: { in: AUTH_METHODS }
  validate :redirect_uris_are_safe

  before_validation :set_credentials, on: :create

  # The client for these credentials: its id and, when it has one, its secret.
  def self.authenticate(uid, secret)
    client = find_by(uid: uid.to_s) or return
    client if client.secret_digest.nil? || ActiveSupport::SecurityUtils.secure_compare(client.secret_digest, OAuth.digest(secret))
  end

  def redirect_uri?(uri)
    redirect_uris.include?(uri.to_s)
  end

  # The answer to its registration (RFC 7591, 3.2.1).
  def registration
    {
      client_id: uid, client_id_issued_at: created_at.to_i, client_name: name, redirect_uris: redirect_uris,
      grant_types: GRANT_TYPES, response_types: %w[ code ], token_endpoint_auth_method: token_endpoint_auth_method,
      **(secret ? { client_secret: secret, client_secret_expires_at: 0 } : {})
    }
  end

  private
    def set_credentials
      self.uid ||= SecureRandom.urlsafe_base64(16)
      self.name = "Claude" if name.blank?
      return if token_endpoint_auth_method == "none"

      @secret = OAuth.random_secret
      self.secret_digest = OAuth.digest(@secret)
    end

    # https, or http back to this machine, and nothing else.
    def redirect_uris_are_safe
      errors.add(:redirect_uris, :blank) if redirect_uris.empty?
      redirect_uris.each do |uri|
        parsed = URI.parse(uri)
        safe = parsed.host.present? && parsed.fragment.nil? && (parsed.scheme == "https" || (parsed.scheme == "http" && LOOPBACK.include?(parsed.hostname)))
        errors.add(:redirect_uris, :invalid) unless safe
      rescue URI::Error
        errors.add(:redirect_uris, :invalid)
      end
    end
end
