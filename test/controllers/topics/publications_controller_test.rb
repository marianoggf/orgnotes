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
  end

  test "only its creator publishes an unpublished card" do
    post topic_publication_url(topics(:others_idea))

    assert_response :not_found
    assert_not topics(:others_idea).reload.published?
  end
end
