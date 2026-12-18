require "test_helper"
require "turbo/broadcastable/test_helper"

class Topics::VersionsControllerTest < ActionDispatch::IntegrationTest
  include Turbo::Broadcastable::TestHelper

  setup { sign_in_as users(:mariano) }

  test "a save redraws the history on the others' forms open on the card, without saying it saved" do
    draft = topics(:papers).edit_draft
    draft.update!(title: "Papeles al día")

    streams = capture_turbo_stream_broadcasts([ draft, :editors ]) { post topic_versions_url(draft), as: :turbo_stream }

    assert_equal "card_history", streams.sole["target"]
    assert_empty streams.sole.css(".saved-note")
  end

  test "the form saves its draft into the card and redraws its history" do
    draft = topics(:papers).edit_draft
    draft.update!(title: "Papeles al día")

    post topic_versions_url(draft), as: :turbo_stream

    assert_equal "Papeles al día", topics(:papers).reload.title
    assert_select "turbo-stream[action=replace][target=card_history]"
    assert_select "turbo-stream[action=replace][target=card_history] template .saved-note[role=status]", "Guardado"
    assert_select "turbo-stream[action=replace][target=card_menu][method=morph] template #card_menu[data-card-path='#{topic_path(topics(:papers))}'] .show-video", text: /Hacer un video/
    assert_select "turbo-stream[action=replace][target=card_publication] template button", 0, "a published card has no Publicar"
    assert_equal users(:mariano), topics(:papers).versions.last.user, "the save is the signed-in user's"
  end

  test "a new card's first save brings Publicar and its tooltip to the form" do
    draft = topics(:new_draft)
    draft.update!(title: "Vacas")

    post topic_versions_url(draft), as: :turbo_stream

    assert_select "turbo-stream[action=replace][target=card_publication] template" do
      assert_select ".publish-split form[action='#{topic_publication_path(draft)}'] button.publish", "Publicar"
      assert_select ".publish-split #publish_tip[role=tooltip]", /solo vos la ves/
    end
    assert_select "turbo-stream[action=replace][target=card_history] template .saved-at .unpublished", "Borrador"
  end

  test "going back to a version from the card's history opens the form there" do
    draft = topics(:papers).edit_draft
    draft.update!(title: "Papeles al día")
    draft.save_card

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
