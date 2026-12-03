require "test_helper"

class Topics::AnimationsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup { sign_in_as users(:mariano) }

  def ready_video(user = users(:mariano))
    Topic::Animation.create!(topic: topics(:papers), user: user, status: :ready,
      script: { "scenes" => [ { "technique" => "phrase", "says" => "Hola.", "text" => "Hola", "start" => 0.0, "length" => 2.0 } ], "length" => 2.0 }).tap do |video|
      video.audio.attach(io: StringIO.new("RIFF"), filename: "video.wav", content_type: "audio/wav")
    end
  end

  test "the card's page has the button and its modal, with how many are left this month" do
    get topic_url(topics(:papers))

    assert_select "button.show-video .beta-badge", "Beta"
    assert_select "#animation-modal #animation-body textarea[name=instructions]"
    assert_select "#animation-body .animation-note", "Te quedan 5 videos de 5 este mes."
  end

  test "asking for a video makes it away from the request, and the modal waits for it" do
    assert_enqueued_with(job: Topic::AnimationJob) do
      post topic_animations_url(topics(:papers)), params: { instructions: "Corto" }, as: :turbo_stream
    end

    video = Topic::Animation.last
    assert_equal [ users(:mariano), "Corto" ], [ video.user, video.instructions ]
    assert video.working?
    assert_select "turbo-stream[action=replace][target=animation-body] .animation-working"
  end

  test "a change is a new video based on the one shown, which is put aside" do
    shown = ready_video

    post topic_animations_url(topics(:papers)), params: { based_on_id: shown.id, instructions: "Más corto" }, as: :turbo_stream

    assert shown.reload.discarded?
    assert_equal shown, Topic::Animation.last.based_on
  end

  test "none is made once the month's are used up" do
    Topic::Animation::PER_MONTH.times { Topic::Animation.create!(topic: topics(:papers), user: users(:mariano), status: :accepted) }

    assert_no_enqueued_jobs do
      post topic_animations_url(topics(:papers)), as: :turbo_stream
    end
    assert_select "turbo-stream .animation-note", "Ya hiciste los 5 videos de este mes. El mes que viene podés hacer más."
  end

  test "the ready video goes first on the card" do
    video = ready_video

    patch animation_url(video)

    assert_redirected_to topic_url(topics(:papers))
    assert_instance_of Block::Animation, topics(:papers).blocks.first
    assert video.reload.accepted?
    follow_redirect!
    assert_select ".card-part .card-video"
  end

  test "Descartar puts the video aside, and the modal asks again" do
    video = ready_video

    delete animation_url(video), as: :turbo_stream

    assert video.reload.discarded?
    assert_select "turbo-stream textarea[name=instructions]"
  end

  test "someone else's video can't be touched" do
    video = ready_video(users(:ana))

    patch animation_url(video)

    assert_response :not_found
    assert video.reload.ready?
  end
end
