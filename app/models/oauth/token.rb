# What a client calls the MCP endpoint with, in a user's name: an access token good for an hour, and a refresh token
# to get a new pair, good for 90 days and only once (it rotates: the old pair goes). Both are kept as digests.
class OAuth::Token < ApplicationRecord
  LIFETIME = 1.hour
  REFRESH_LIFETIME = 90.days

  belongs_to :client
  belongs_to :user

  # A new pair for the user. Returns the token endpoint's answer (RFC 6749, 5.1), the only place the tokens show.
  def self.issue(client:, user:)
    where(refresh_expires_at: ..Time.current).delete_all
    access, refresh = OAuth.random_secret, OAuth.random_secret
    create!(client: client, user: user, access_digest: OAuth.digest(access), refresh_digest: OAuth.digest(refresh),
      expires_at: LIFETIME.from_now, refresh_expires_at: REFRESH_LIFETIME.from_now)
    { access_token: access, token_type: "Bearer", expires_in: LIFETIME.to_i, refresh_token: refresh, scope: OAuth::SCOPE }
  end

  # The token for an access token that's still good, while its user is still allowed in.
  def self.authenticate(access)
    token = find_by(access_digest: OAuth.digest(access), expires_at: Time.current..)
    token if token && User.allowed?(token.user.email)
  end

  # A new pair for a refresh token of the client's that's still good, whose user is still allowed in; the old pair
  # goes, used or refused, so a refresh token works once. Nil when it can't be traded.
  def self.refresh(refresh, client:)
    token = find_by(refresh_digest: OAuth.digest(refresh), client: client) or return
    return unless where(id: token.id).delete_all == 1
    return unless token.refresh_expires_at.future? && User.allowed?(token.user.email)

    issue(client: client, user: token.user)
  end
end
