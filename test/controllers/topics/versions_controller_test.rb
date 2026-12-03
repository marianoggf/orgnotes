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
    assert_select "turbo-stream[action=replace][target=card_publication] template button", 0, "a published card has no Publicar"
    assert_equal users(:mariano), topics(:papers).versions.last.user, "the save is the signed-in user's"
  end

  test "from the floppy disk the note says just \"Guardado\"" do
    draft = topics(:papers).edit_draft

    post topic_versions_url(draft), params: { button: true }, as: :turbo_stream

    assert_select "turbo-stream[target=card_history] template .saved-note", "Guardado"
  end

  test "a new card's first save brings Publicar and its ? to the form" do
    draft = topics(:new_draft)
    draft.update!(title: "Vacas")

    post topic_versions_url(draft), as: :turbo_stream

    assert_select "turbo-stream[action=replace][target=card_publication] template" do
      assert_select ".publish-split form[action='#{topic_publication_path(draft)}'] button.publish", "Publicar"
      assert_select ".publish-split .publish-help[aria-label=?] [role=tooltip]", "¿Qué es un borrador?", text: /solo vos la ves/
    end
    assert_select "turbo-stream[action=replace][target=card_history] template .saved-at .unpublished", "Borrador"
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
