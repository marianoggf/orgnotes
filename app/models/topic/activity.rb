# What someone did to a card everyone sees, for the bell of everyone else (decision 116): published it, edited it or
# deleted it. A card that isn't published yet makes none, since only its creator sees it: publishing it is what the
# others hear of first. A run of saves by one person, each within RUN of the one before, is one activity that counts
# its saves, so five minutes of editing is one line and not one per save.
class Topic::Activity < ApplicationRecord
  ACTIONS = %w[ published edited deleted ].freeze
  # How far back the bell looks.
  SHOWN = 30.days
  RUN = 1.hour

  belongs_to :topic
  # Whoever did it, the assistant and the connector in the name of whoever asked (decision 80). A user who leaves
  # leaves theirs without one.
  belongs_to :user, optional: true

  validates :action, inclusion: { in: ACTIONS }

  # `user` did `action` to the published `topic`. A save right after their last one on it adds to that one.
  def self.record(topic, action, user: Current.user)
    return unless user && topic.published?

    last = topic.activities.order(:updated_at).last
    if action == "edited" && last&.action == "edited" && last.user_id == user.id && last.updated_at > RUN.ago
      last.update!(saves: last.saves + 1)
    else
      topic.activities.create!(action: action, user: user)
    end
  end

  # What the others did in the last SHOWN that `user` may see, newest first: on the cards they see, and the deletions
  # of the published cards, which say no title. What happened to a card before it was deleted goes with it.
  def self.news_for(user)
    where(updated_at: SHOWN.ago..).where.not(user: user).where.not(user: nil)
      .joins(:topic).where("topic_activities.action = ? OR topics.deleted_at IS NULL", "deleted")
      .includes(:user, topic: :organization).order(updated_at: :desc)
  end

  # Whether `user` has news they haven't seen: anything after they last opened the bell.
  def self.unread_for?(user)
    news_for(user).then { |news| user.news_read_at ? news.where(updated_at: user.news_read_at..) : news }.exists?
  end

  def new_to?(user)
    user.news_read_at.nil? || updated_at > user.news_read_at
  end
end
