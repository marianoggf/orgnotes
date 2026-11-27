require "test_helper"

class Topics::VersionsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano) }

  test "the form saves its draft into the card and redraws its history" do
    draft = topics(:papers).edit_draft
    draft.update!(title: "Papeles al día")

    post topic_versions_url(draft), as: :turbo_stream

    assert_equal "Papeles al día", topics(:papers).reload.title
    assert_select "turbo-stream[action=replace][target=card_history]"
    assert_select "turbo-stream[action=replace][target=card_view] template", text: /Ver completo/
  end

  test "a saved topic has nothing to save" do
    post topic_versions_url(topics(:papers)), as: :turbo_stream

    assert_response :not_found
  end
end
