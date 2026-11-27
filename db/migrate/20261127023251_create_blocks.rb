class CreateBlocks < ActiveRecord::Migration[8.1]
  def change
    create_table :blocks do |t|
      t.references :topic, null: false, foreign_key: true
      t.string :type, null: false
      t.integer :position, null: false
      t.jsonb :content, null: false

      t.timestamps
    end
    add_index :blocks, [ :topic_id, :position ]
  end
end
