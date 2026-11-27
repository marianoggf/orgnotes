class CreateTopics < ActiveRecord::Migration[8.1]
  def change
    create_table :topics do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :title, null: false, default: ""
      t.integer :position
      t.boolean :draft, null: false, default: true
      t.references :original, foreign_key: { to_table: :topics }

      t.timestamps
    end
    add_index :topics, [ :organization_id, :position ]
  end
end
