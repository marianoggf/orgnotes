# Who made each version of a card (MAR-67). Versions from before have none.
class AddUserToTopicVersions < ActiveRecord::Migration[8.1]
  def change
    add_reference :topic_versions, :user, foreign_key: true
  end
end
