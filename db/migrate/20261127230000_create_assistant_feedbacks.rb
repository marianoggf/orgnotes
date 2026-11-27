class CreateAssistantFeedbacks < ActiveRecord::Migration[8.1]
  def change
    create_table :assistant_feedbacks do |t|
      t.references :user, null: false, foreign_key: true
      t.references :organization, null: false, foreign_key: true
      t.references :conversation, foreign_key: { to_table: :assistant_conversations, on_delete: :nullify }
      t.string :vote, null: false
      t.text :comment
      t.jsonb :card
      t.jsonb :transcript, null: false, default: []
      t.jsonb :instructions, null: false, default: {}
      t.string :revision
      t.string :issue_url
      t.timestamps
    end
  end
end
