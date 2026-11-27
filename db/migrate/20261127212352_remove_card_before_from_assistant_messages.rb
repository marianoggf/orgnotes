class RemoveCardBeforeFromAssistantMessages < ActiveRecord::Migration[8.1]
  def change
    remove_column :assistant_messages, :card_before, :jsonb
  end
end
