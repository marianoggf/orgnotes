class AddSeenAtToTopicAnimations < ActiveRecord::Migration[8.1]
  def change
    # When the user closed the notice that told them how it ended (decision 94).
    add_column :topic_animations, :seen_at, :datetime
  end
end
