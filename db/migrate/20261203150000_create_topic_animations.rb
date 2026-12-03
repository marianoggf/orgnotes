class CreateTopicAnimations < ActiveRecord::Migration[8.1]
  def change
    create_table :topic_animations do |t|
      t.references :topic, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      # The video it changes, when it was asked for as a change to one.
      t.references :based_on, foreign_key: { to_table: :topic_animations }
      t.text :instructions, null: false, default: ""
      t.string :status, null: false, default: "working"
      t.jsonb :script
      t.string :failure
      t.timestamps
    end
    add_index :topic_animations, %i[ user_id created_at ]
  end
end
