# An idea or a problem a user sends from the footer of every page ("¿Una idea o algo que anda mal? Contanos"), with
# the page they were on and the code's revision. It becomes a Linear issue (Feedback::Issue), filed away from the
# request.
class Feedback < ApplicationRecord
  belongs_to :user

  normalizes :comment, with: ->(comment) { comment.strip }
  validates :comment, presence: true

  after_create_commit -> { FeedbackIssueJob.perform_later(self) }

  # Files its Linear issue, once.
  def file_issue
    update!(issue_url: Issue.new(self).create) unless issue_url
  end
end
