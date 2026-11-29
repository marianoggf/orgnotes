# What the consent page hands the client when the user presses Permitir: good once, for five minutes, for that client
# and redirect_uri, and only with the verifier whose challenge it was made with (PKCE, S256).
class OAuth::Code < ApplicationRecord
  LIFETIME = 5.minutes

  belongs_to :client
  belongs_to :user

  # A new code for the user and the client. Returns the code itself, which is kept only as a digest.
  def self.issue(client:, user:, redirect_uri:, code_challenge:)
    where(expires_at: ..Time.current).delete_all
    OAuth.random_secret.tap do |code|
      create!(client: client, user: user, redirect_uri: redirect_uri, code_challenge: code_challenge, digest: OAuth.digest(code), expires_at: LIFETIME.from_now)
    end
  end

  # The user the code was for, when it's still good, it's this client's, it comes with the same redirect_uri and the
  # verifier matches its challenge. Used or not, it's gone after, so it can't be tried twice.
  def self.redeem(code, client:, redirect_uri:, verifier:)
    found = find_by(digest: OAuth.digest(code)) or return
    return unless where(id: found.id).delete_all == 1

    found.user if found.client_id == client.id && found.expires_at.future? && found.redirect_uri == redirect_uri.to_s && found.verified_by?(verifier)
  end

  def verified_by?(verifier)
    ActiveSupport::SecurityUtils.secure_compare(Base64.urlsafe_encode64(Digest::SHA256.digest(verifier.to_s), padding: false), code_challenge)
  end
end
