class AddTopicToFeedbacks < ActiveRecord::Migration[8.1]
  def change
    # The card whose video it's about, when it was sent from the video's modal (decision 95).
    add_reference :feedbacks, :topic, foreign_key: { on_delete: :nullify }
  end
end
