class CreateSettings < ActiveRecord::Migration[8.1]
  def change
    # What the app does for everyone, one row (decision 125): whether the assistant offers its proposals.
    create_table :settings do |t|
      t.boolean :proposals, null: false, default: false
      t.timestamps
    end
  end
end
