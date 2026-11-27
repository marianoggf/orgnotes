class CreateTopicVersions < ActiveRecord::Migration[8.1]
  def change
    create_table :topic_versions do |t|
      t.references :topic, null: false, foreign_key: true
      t.string :title, null: false, default: ""
      t.jsonb :blocks, null: false, default: []
      t.boolean :undone, null: false, default: false

      t.timestamps
    end
  end
end
