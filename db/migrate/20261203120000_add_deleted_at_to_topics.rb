# A deleted card stays in the database, hidden from everyone, for Mariano to bring back by hand (MAR-65, decision 85).
class AddDeletedAtToTopics < ActiveRecord::Migration[8.1]
  def change
    add_column :topics, :deleted_at, :datetime
  end
end
