# Files what a user sent from the footer as a Linear issue (Feedback#file_issue), away from the request: Claude
# drafts it first.
class FeedbackIssueJob < ApplicationJob
  def perform(feedback)
    feedback.file_issue
  end
end
