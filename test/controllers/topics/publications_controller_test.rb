require "test_helper"

class Topics::PublicationsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano) }

  test "Publicar makes the card seen by everyone, and its page flashes" do
    post topic_publication_url(topics(:idea))

    assert_redirected_to topic_url(topics(:idea))
    assert topics(:idea).reload.published?
    follow_redirect!
    assert_select ".card.card-new"
    assert_select "button.publish", 0
    assert_select ".toast[role=status]", "Publicada. Ahora la ven todos."

    get topic_url(topics(:idea))
    assert_select ".toast", 0, "only once, right after publishing"
  end

  test "only its creator publishes an unpublished card" do
    post topic_publication_url(topics(:others_idea))

    assert_response :not_found
    assert_not topics(:others_idea).reload.published?
  end

  test "Publicar from a new card's form saves its draft one last time, publishes the card and opens its page" do
    draft = topics(:new_draft)
    draft.update!(title: "Vacas")
    card = draft.save_card
    draft.update!(title: "Vacas lecheras")

    post topic_publication_url(draft)

    assert_redirected_to topic_url(card)
    assert_equal [ "Vacas lecheras", true ], [ card.reload.title, card.published? ]
    assert_not Topic.exists?(draft.id), "the draft goes, as with Ver completo"
    follow_redirect!
    assert_select ".card.card-new h2", "Vacas lecheras"
    assert_select ".toast[role=status]", "Publicada. Ahora la ven todos."
  end

  test "a draft of someone else's card, or of a published one, isn't published from the form" do
    others = topics(:others_idea).edit_draft
    published = topics(:papers).edit_draft

    post topic_publication_url(others)
    assert_response :not_found
    post topic_publication_url(published)
    assert_response :not_found
    assert Topic.exists?(others.id) && Topic.exists?(published.id)
  end
end
