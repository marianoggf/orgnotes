class CreateAssistantMessages < ActiveRecord::Migration[8.1]
  def change
    create_table :assistant_messages do |t|
      t.references :conversation, null: false, foreign_key: { to_table: :assistant_conversations }
      t.string :role, null: false
      t.jsonb :content, null: false, default: []
      t.text :text
      t.jsonb :pending_results, null: false, default: []
      t.boolean :dropped, null: false, default: false

      t.timestamps
    end
  end
end
