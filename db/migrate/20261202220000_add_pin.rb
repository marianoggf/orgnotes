# A PIN of the app's own, after Google (decision 76). The sessions open when it ships have no unlocked_at, so they ask
# for it on their next request.
class AddPin < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :pin_digest, :string
    add_column :sessions, :unlocked_at, :datetime
    add_column :sessions, :pin_failures, :integer, default: 0, null: false
  end
end
