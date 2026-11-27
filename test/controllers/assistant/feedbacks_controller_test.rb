require "test_helper"

class Assistant::FeedbacksControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup { sign_in_as users(:mariano) }

  test "a thumb from a draft's form is kept, and the form comes back empty, saying thanks" do
    assert_difference "Assistant::Feedback.count" do
      assert_enqueued_with(job: Assistant::FeedbackIssueJob) do
        post assistant_feedbacks_url, params: { topic_id: topics(:new_draft).id, vote: "down", comment: "Puso un link" }, as: :turbo_stream
      end
    end

    feedback = Assistant::Feedback.last
    assert_equal [ users(:mariano), "down", "Puso un link", assistant_conversations(:on_draft) ], [ feedback.user, feedback.vote, feedback.comment, feedback.conversation ]
    assert_select "turbo-stream[action=replace][target=assistant_feedback] form#assistant_feedback" do
      assert_select ".feedback-q", "Gracias, lo voy a tener en cuenta."
      assert_select "textarea[name=comment]", text: ""
    end
  end

  test "only from a draft" do
    post assistant_feedbacks_url, params: { topic_id: topics(:people).id, vote: "up" }, as: :turbo_stream

    assert_response :not_found
  end
end
