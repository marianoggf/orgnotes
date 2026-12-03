require "test_helper"

class Topics::AnimationFeedbacksControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:mariano)
    @card = topics(:papers)
  end

  test "what a user says of a card's video is filed while they wait, kept with the card and its address, and the line says thanks" do
    filed = []
    with_claude_answering(drafted) do
      with_linear_filing("https://linear.app/marianoggf/issue/MAR-50", filed: filed) do
        assert_difference("Feedback.count") { post topic_animation_feedback_url(@card), params: { comment: "La voz dice mal el apellido" }, as: :turbo_stream }
      end
    end

    feedback = Feedback.last
    assert_equal [ users(:mariano), @card, "La voz dice mal el apellido", topic_url(@card), "https://linear.app/marianoggf/issue/MAR-50" ],
      [ feedback.user, feedback.topic, feedback.comment, feedback.page, feedback.issue_url ]
    assert_includes filed.first[:description], "**Desde:** #{topic_url(@card)}"
    assert_select "turbo-stream[action=replace][target='animation-feedback-#{@card.id}'] p#animation-feedback-#{@card.id}", "🙌 ¡Gracias! Le llegó a Mariano."
  end

  test "when it can't be filed, the line comes back open with what they wrote, saying so, and nothing is kept" do
    assert_no_difference("Feedback.count") { post topic_animation_feedback_url(@card), params: { comment: "La voz dice mal el apellido" }, as: :turbo_stream }

    assert_response :unprocessable_entity
    assert_select "turbo-stream[action=replace][target='animation-feedback-#{@card.id}'] details#animation-feedback-#{@card.id}[open]" do
      assert_select "textarea[name=comment]", "La voz dice mal el apellido"
      assert_select ".feedback-failed", "No se pudo enviar. Probá de nuevo en un rato."
    end
  end

  test "a card that isn't theirs to see takes none" do
    assert_no_difference("Feedback.count") { post topic_animation_feedback_url(topics(:others_idea)), params: { comment: "Hola" }, as: :turbo_stream }
    assert_response :not_found
  end

  private
    def drafted
      claude_message(:tool_use, { type: "tool_use", id: "d1", name: "file_issue", input: { type: "Polish", title: "La voz pronuncia mal un apellido" } })
    end
end
