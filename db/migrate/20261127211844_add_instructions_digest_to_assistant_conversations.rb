class AddInstructionsDigestToAssistantConversations < ActiveRecord::Migration[8.1]
  def change
    add_column :assistant_conversations, :instructions_digest, :string
  end
end
