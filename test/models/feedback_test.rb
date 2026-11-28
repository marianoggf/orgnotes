require "test_helper"

class FeedbackTest < ActiveSupport::TestCase
  test "what a user sends is kept with its page once its issue is filed" do
    feedback = users(:mariano).feedbacks.new(comment: "  No me deja subir un PDF  ", page: "/topics/1")

    with_claude_answering(drafted) do
      with_linear_filing("https://linear.app/marianoggf/issue/MAR-40") { assert feedback.deliver }
    end

    feedback.reload
    assert_equal [ "No me deja subir un PDF", "/topics/1", "https://linear.app/marianoggf/issue/MAR-40" ], [ feedback.comment, feedback.page, feedback.issue_url ]
    assert_no_changes(-> { feedback.reload.issue_url }) { feedback.file_issue }
  end

  test "when Linear fails or isn't set up, nothing is kept, so it can be sent again" do
    with_claude_answering(drafted) do
      with_linear_filing(RuntimeError.new("Linear answered 500")) do
        assert_no_difference("Feedback.count") { assert_not users(:mariano).feedbacks.new(comment: "Hola").deliver }
      end
    end

    assert_no_difference("Feedback.count") { assert_not users(:mariano).feedbacks.new(comment: "Hola").deliver }
  end

  test "an empty comment isn't sent" do
    assert_no_difference("Feedback.count") { assert_not users(:mariano).feedbacks.new(comment: "   ").deliver }
  end

  private
    def drafted
      claude_message(:tool_use, { type: "tool_use", id: "d1", name: "file_issue", input: { type: "Bug", title: "No deja subir un PDF" } })
    end
end
