require "test_helper"

class FeedbacksControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano) }

  test "every page ends with the footer that opens the modal to send an idea or a problem, from that page" do
    get organizations_url

    assert_select "footer.site-foot", /¿Una idea o algo que anda mal\?/ do
      assert_select "button[data-modal-id-param=feedback-modal]", "Contanos"
      assert_select "dialog#feedback-modal form#feedback_form input[name=page][value=?]", "/organizations"
    end
  end

  test "what a user sends is filed while they wait, kept with its page and the revision, and the modal says thanks" do
    with_claude_answering(drafted) do
      with_linear_filing("https://linear.app/marianoggf/issue/MAR-40") do
        assert_difference("Feedback.count") { post feedbacks_url, params: { comment: "No me deja subir un PDF", page: "/topics/1" }, as: :turbo_stream }
      end
    end

    feedback = Feedback.last
    assert_equal [ users(:mariano), "No me deja subir un PDF", "/topics/1", Rails.configuration.x.revision, "https://linear.app/marianoggf/issue/MAR-40" ],
      [ feedback.user, feedback.comment, feedback.page, feedback.revision, feedback.issue_url ]
    assert_select "turbo-stream[action=replace][target=feedback_form] #feedback_form h3", "¡Gracias!"
  end

  test "when it can't be filed, the form comes back with what they wrote, saying so, and nothing is kept" do
    assert_no_difference("Feedback.count") { post feedbacks_url, params: { comment: "No me deja subir un PDF", page: "/topics/1" }, as: :turbo_stream }

    assert_response :unprocessable_entity
    assert_select "turbo-stream[action=replace][target=feedback_form] form#feedback_form" do
      assert_select "textarea[name=comment]", "No me deja subir un PDF"
      assert_select "input[name=page][value=?]", "/topics/1"
      assert_select ".feedback-failed", "No se pudo enviar. Probá de nuevo en un rato."
    end
  end

  test "an empty comment isn't kept" do
    assert_no_difference("Feedback.count") { post feedbacks_url, params: { comment: " " }, as: :turbo_stream }
    assert_response :unprocessable_entity
  end

  private
    def drafted
      claude_message(:tool_use, { type: "tool_use", id: "d1", name: "file_issue", input: { type: "Bug", title: "No deja subir un PDF" } })
    end
end
