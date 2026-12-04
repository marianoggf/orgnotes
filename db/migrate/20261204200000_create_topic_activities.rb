class CreateTopicActivities < ActiveRecord::Migration[8.1]
  def change
    # What someone did to a published card, for the bell of everyone else (decision 116): published, edited or
    # deleted it. A run of saves by one person is one activity, with how many saves it took.
    create_table :topic_activities do |t|
      t.references :topic, null: false, foreign_key: true
      t.references :user, foreign_key: true
      t.string :action, null: false
      t.integer :saves, null: false, default: 1
      t.timestamps
    end
    add_index :topic_activities, :updated_at

    # When the user last opened the bell: what came after is new to them.
    add_column :users, :news_read_at, :datetime
  end
end
