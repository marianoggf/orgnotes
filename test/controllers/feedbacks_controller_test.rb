require "test_helper"

class FeedbacksControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup { sign_in_as users(:mariano) }

  test "every page ends with the footer that opens the modal to send an idea or a problem, from that page" do
    get organizations_url

    assert_select "footer.site-foot", /¿Una idea o algo que anda mal\?/ do
      assert_select "button[data-modal-id-param=feedback-modal]", "Contanos"
      assert_select "dialog#feedback-modal form#feedback_form input[name=page][value=?]", "/organizations"
    end
  end

  test "what a user sends is kept with its page and the revision, and the modal says thanks" do
    assert_difference "Feedback.count" do
      assert_enqueued_with(job: FeedbackIssueJob) do
        post feedbacks_url, params: { comment: "No me deja subir un PDF", page: "/topics/1" }, as: :turbo_stream
      end
    end

    feedback = Feedback.last
    assert_equal [ users(:mariano), "No me deja subir un PDF", "/topics/1", Rails.configuration.x.revision ], [ feedback.user, feedback.comment, feedback.page, feedback.revision ]
    assert_select "turbo-stream[action=replace][target=feedback_form] #feedback_form h3", "¡Gracias!"
  end

  test "an empty comment isn't kept" do
    assert_no_difference("Feedback.count") { post feedbacks_url, params: { comment: " " }, as: :turbo_stream }
    assert_response :unprocessable_entity
  end
end
