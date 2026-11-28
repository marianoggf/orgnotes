require "test_helper"

class FeedbackTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  test "what a user sends keeps its page and becomes an issue, filed once" do
    assert_enqueued_with(job: FeedbackIssueJob) do
      users(:mariano).feedbacks.create!(comment: "  No me deja subir un PDF  ", page: "/topics/1")
    end

    feedback = Feedback.last
    assert_equal [ "No me deja subir un PDF", "/topics/1" ], [ feedback.comment, feedback.page ]
    feedback.update!(issue_url: "https://linear.app/marianoggf/issue/MAR-40")
    assert_no_changes(-> { feedback.reload.issue_url }) { feedback.file_issue }
  end

  test "an empty comment isn't sent" do
    assert_not users(:mariano).feedbacks.new(comment: "   ").valid?
  end
end
