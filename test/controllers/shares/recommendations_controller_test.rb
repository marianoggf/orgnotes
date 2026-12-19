require "test_helper"

class Shares::RecommendationsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    @share = Share.create!(user: users(:mariano), text: "El techo del galpón")
    sign_in_as users(:mariano)
  end

  test "asking for cards queues the round, and the page says it's looking at once" do
    assert_enqueued_with(job: Share::RecommendJob, args: [ @share ]) do
      post share_recommendation_url(@share), as: :turbo_stream
    end

    assert_response :success
    assert @share.reload.recommending?
    assert_select "turbo-stream[action=replace][target=share] .share-working b", "Buscando las tarjetas más parecidas…"
  end

  test "without Turbo it goes back to the share's page" do
    post share_recommendation_url(@share)

    assert_redirected_to share_url(@share)
  end

  test "one round at a time" do
    @share.update!(recommending_at: Time.current)

    assert_no_enqueued_jobs { post share_recommendation_url(@share), as: :turbo_stream }
  end

  test "the round's cards reach the page over its stream" do
    answer = claude_message(:end_turn, { type: "text", text: { cards: [ { topic_id: topics(:shed).id, reason: "Habla del techo" } ] }.to_json })

    with_claude_answering(answer) do
      perform_enqueued_jobs { post share_recommendation_url(@share), as: :turbo_stream }
    end

    assert_equal [ topics(:shed) ], @share.reload.latest.map(&:topic)
  end

  test "someone else's share isn't there" do
    theirs = Share.create!(user: users(:ana), text: "De Ana")

    post share_recommendation_url(theirs), as: :turbo_stream

    assert_response :not_found
  end
end
