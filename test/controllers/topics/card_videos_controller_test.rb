require "test_helper"

class Topics::CardVideosControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:mariano)
    @card = topics(:papers)
    video = Topic::Animation.create!(topic: @card, user: users(:mariano), status: :ready,
      script: { "scenes" => [ { "technique" => "phrase", "says" => "Hola.", "text" => "Hola", "start" => 0.0, "length" => 2.0 } ], "length" => 2.0 })
    video.audio.attach(io: StringIO.new("RIFF"), filename: "video.wav", content_type: "audio/wav")
    video.accept
    @block = Topic::Animation.on_card(@card.reload)
  end

  test "the card's video is taken off the card, as one version of it: the page loses it and the modal asks for a new one" do
    assert_difference -> { @card.versions.count }, 1 do
      delete topic_card_video_url(@card), as: :turbo_stream
    end

    assert_nil Topic::Animation.on_card(@card.reload)
    assert_select "turbo-stream[action=remove][targets=?]", ".card-part[data-block-id='#{@block.id}']"
    assert_select "turbo-stream[action=replace][target='animation-body-#{@card.id}']" do
      assert_select "form#animation-ask textarea[name=instructions]"
      assert_select ".card-video", count: 0
    end
    assert_select "turbo-stream[action=replace][target=animation-notices]"
  end

  test "what the user had asked to change in it goes with it" do
    failed = Topic::Animation.create!(topic: @card, user: users(:mariano), status: :failed, failure: "voice", instructions: "Más corto")

    delete topic_card_video_url(@card), as: :turbo_stream

    assert failed.reload.discarded?
    assert_select "turbo-stream .animation-failed", count: 0
  end

  test "a card with no video stays as it is" do
    assert_no_difference -> { topics(:people).versions.count } do
      delete topic_card_video_url(topics(:people)), as: :turbo_stream
    end
    assert_response :success
  end

  test "a card that isn't theirs to see isn't touched" do
    delete topic_card_video_url(topics(:others_idea)), as: :turbo_stream
    assert_response :not_found
  end
end
