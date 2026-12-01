# The connector's sign-in (decision 54): the clients that registered (Claude Code, claude.ai), the codes the consent
# page hands them, and the tokens they trade the codes for. Secrets, codes and tokens are kept as digests only.
class CreateOAuthTables < ActiveRecord::Migration[8.1]
  def change
    create_table :oauth_clients do |t|
      t.string :uid, null: false, index: { unique: true }
      t.string :secret_digest
      t.string :name, null: false
      t.string :redirect_uris, array: true, default: [], null: false
      t.timestamps
    end

    create_table :oauth_codes do |t|
      t.references :client, null: false, foreign_key: { to_table: :oauth_clients }
      t.references :user, null: false, foreign_key: true
      t.string :digest, null: false, index: { unique: true }
      t.string :redirect_uri, null: false
      t.string :code_challenge, null: false
      t.datetime :expires_at, null: false
      t.timestamps
    end

    create_table :oauth_tokens do |t|
      t.references :client, null: false, foreign_key: { to_table: :oauth_clients }
      t.references :user, null: false, foreign_key: true
      t.string :access_digest, null: false, index: { unique: true }
      t.string :refresh_digest, null: false, index: { unique: true }
      t.datetime :expires_at, null: false
      t.datetime :refresh_expires_at, null: false
      t.timestamps
    end
  end
end
