require "test_helper"

class Topics::VersionsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano) }

  test "the form saves its draft into the card and redraws its history" do
    draft = topics(:papers).edit_draft
    draft.update!(title: "Papeles al día")

    post topic_versions_url(draft), as: :turbo_stream

    assert_equal "Papeles al día", topics(:papers).reload.title
    assert_select "turbo-stream[action=replace][target=card_history]"
    assert_select "turbo-stream[action=replace][target=card_history] template .saved-note[role=status]", "Guardado automáticamente"
    assert_select "turbo-stream[action=replace][target=card_view] template", text: /Guardar y ver completo/
  end

  test "from the floppy disk the note says just \"Guardado\"" do
    draft = topics(:papers).edit_draft

    post topic_versions_url(draft), params: { button: true }, as: :turbo_stream

    assert_select "turbo-stream[target=card_history] template .saved-note", "Guardado"
  end

  test "going back to a version from the card's history opens the form there" do
    draft = topics(:papers).edit_draft
    draft.update!(title: "Papeles al día")
    draft.publish

    patch version_url(topics(:papers).versions.first)

    draft = topics(:papers).reload.draft_copy
    assert_redirected_to edit_topic_url(draft)
    assert_equal [ "Papeles", "Papeles" ], [ draft.title, topics(:papers).title ]
    assert_equal [ "Papeles al día" ], topics(:papers).versions.undone.map(&:title)
  end

  test "a saved topic has nothing to save" do
    post topic_versions_url(topics(:papers)), as: :turbo_stream

    assert_response :not_found
  end
end
