# A session started with the developer strategy, in development, has no PIN and never locks (decision 88).
class AddDeveloperToSessions < ActiveRecord::Migration[8.1]
  def change
    add_column :sessions, :developer, :boolean, default: false, null: false
  end
end
