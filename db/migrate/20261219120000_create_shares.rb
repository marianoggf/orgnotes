class CreateShares < ActiveRecord::Migration[8.1]
  def change
    # What a phone shares to the app from another one (decision 134): its text, here; its files, attached. The cards
    # the assistant recommended for it, three at a time, and whether it's looking for more.
    create_table :shares do |t|
      t.references :user, null: false, foreign_key: true
      t.text :text, null: false, default: ""
      t.jsonb :recommended, null: false, default: []
      t.datetime :recommending_at
      t.string :error
      t.timestamps
    end
  end
end
