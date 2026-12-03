# An idea or a problem a user sends from the footer of every page ("¿Una idea o algo que anda mal? Contanos"), with
# the page they were on and the code's revision. It becomes a Linear issue (Feedback::Issue) while the user waits,
# so the modal only says thanks once it's there. One sent from a card's video modal (decision 90) is about that
# video: it keeps the card, and its issue takes a copy of the video.
class Feedback < ApplicationRecord
  belongs_to :user
  belongs_to :topic, optional: true

  normalizes :comment, with: ->(comment) { comment.strip }
  validates :comment, presence: true

  # Keeps it and files its issue. When the issue can't be filed (Linear or Claude fails, or there are no
  # credentials), nothing is kept, so the user can send it again.
  def deliver
    return false unless save

    file_issue
    issue_url? || discard
  rescue StandardError => error
    Rails.error.report(error)
    discard
  end

  # Files its Linear issue, once.
  def file_issue
    update!(issue_url: Issue.new(self).create) unless issue_url
  end

  private
    def discard
      destroy
      false
    end
end
