# The field under the card form's card has a conversation of its own, apart from the widget's, and each
# instruction sent from it keeps the card as it was, so Descartar can put it back.
class AddInstructionsToAssistantConversations < ActiveRecord::Migration[8.1]
  def change
    add_column :assistant_conversations, :instructions, :boolean, default: false, null: false
    add_column :assistant_messages, :card_before, :jsonb
  end
end
