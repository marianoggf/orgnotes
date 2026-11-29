# The assistant on the frequent questions answers about the app, not about an organization.
class AllowFaqConversations < ActiveRecord::Migration[8.1]
  def change
    change_column_null :assistant_conversations, :organization_id, true
  end
end
