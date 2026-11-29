# The connector's sign-in (decision 54): an OAuth 2.1 authorization server written out, without a gem. Claude registers
# itself as a client, the user allows it on the consent page with the app's own session (Google), and the code it gets
# there is traded for tokens to call the MCP endpoint with, in the user's name.
module OAuth
  # The one scope there is: the cards the user sees, to read, create and change.
  SCOPE = "cards".freeze

  def self.table_name_prefix
    "oauth_"
  end

  # Secrets, codes and tokens are random and long, so they're kept as a SHA-256 of them: enough to find them again,
  # useless to anyone who reads the database.
  def self.digest(secret)
    Digest::SHA256.hexdigest(secret.to_s)
  end

  def self.random_secret
    SecureRandom.urlsafe_base64(32)
  end
end
