class AddWelcomeClosedAtToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :welcome_closed_at, :datetime
  end
end
