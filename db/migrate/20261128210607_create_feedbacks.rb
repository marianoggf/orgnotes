class CreateFeedbacks < ActiveRecord::Migration[8.1]
  def change
    create_table :feedbacks do |t|
      t.references :user, null: false, foreign_key: true
      t.text :comment, null: false
      t.string :page
      t.string :revision
      t.string :issue_url
      t.timestamps
    end
  end
end
