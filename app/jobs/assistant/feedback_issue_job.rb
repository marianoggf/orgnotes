# Files a thumb down's Linear issue (Assistant::Feedback#file_issue), away from the request: Claude drafts it first.
class Assistant::FeedbackIssueJob < ApplicationJob
  def perform(feedback)
    feedback.file_issue
  end
end
