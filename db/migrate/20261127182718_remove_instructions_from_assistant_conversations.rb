# The card form has no widget any more: a draft's only conversation is the field's. The widget's conversations on
# drafts go, with their messages and the files uploaded in them, and so does the flag that told the two apart.
class RemoveInstructionsFromAssistantConversations < ActiveRecord::Migration[8.1]
  def up
    widget_on_drafts = "SELECT id FROM assistant_conversations WHERE topic_id IS NOT NULL AND NOT instructions"
    messages = "SELECT id FROM assistant_messages WHERE conversation_id IN (#{widget_on_drafts})"

    ActiveStorage::Attachment.where(record_type: "Assistant::Message").where("record_id IN (#{messages})").find_each(&:purge)
    execute "DELETE FROM assistant_messages WHERE conversation_id IN (#{widget_on_drafts})"
    execute "DELETE FROM assistant_conversations WHERE id IN (#{widget_on_drafts})"
    remove_column :assistant_conversations, :instructions
  end

  def down
    add_column :assistant_conversations, :instructions, :boolean, default: false, null: false
    execute "UPDATE assistant_conversations SET instructions = true WHERE topic_id IS NOT NULL"
  end
end
