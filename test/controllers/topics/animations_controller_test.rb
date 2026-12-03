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
    assert_select "#animation-modal .animation-body textarea[name=instructions]"
    assert_select ".animation-body .animation-left", "5 de 5 este mes"
  end

  test "asking for a video makes it away from the request, and the modal waits for it" do
    assert_enqueued_with(job: Topic::AnimationJob) do
      post topic_animations_url(topics(:papers)), params: { instructions: "Corto" }, as: :turbo_stream
    end

    video = Topic::Animation.last
    assert_equal [ users(:mariano), "Corto" ], [ video.user, video.instructions ]
    assert video.working?
    assert_select "turbo-stream[action=replace][target^=animation-body-] .animation-working[data-controller=animation]" do |working|
      assert_equal animation_path(video), working.first["data-animation-url-value"]
      assert_in_delta Topic::Animation::LIMIT.to_i, working.first["data-animation-left-value"].to_i, 2
    end
  end

  test "asking twice makes one video: the second finds it being made" do
    assert_enqueued_jobs 1, only: Topic::AnimationJob do
      2.times { post topic_animations_url(topics(:papers)), as: :turbo_stream }
    end

    assert_equal 1, Topic::Animation.where(topic: topics(:papers)).count
    assert_select "turbo-stream .animation-working"
  end

  test "a change is a new video based on the one shown, which stays until the change is ready" do
    shown = ready_video

    post topic_animations_url(topics(:papers)), params: { based_on_id: shown.id, instructions: "Más corto" }, as: :turbo_stream

    assert shown.reload.ready?
    assert_equal shown, Topic::Animation.last.based_on
    assert_select "turbo-stream .animation-working"
  end

  test "a change that failed leaves the video it changed in the modal, with what happened" do
    shown = ready_video
    Topic::Animation.create!(topic: topics(:papers), user: users(:mariano), based_on: shown, status: :failed, failure: "late")

    get topic_url(topics(:papers))

    assert_select ".animation-body .animation-failed", "El video tardó demasiado y se canceló. No gastó ninguno de los tuyos; probá de nuevo. Te queda el video que ya tenías."
    assert_select ".animation-body .card-video"
    assert_select ".animation-body input[name=based_on_id][value='#{shown.id}']"
    assert_select ".animation-body form[action='#{animation_path(shown)}'] input[name=_method][value=patch]"
  end

  test "while it's made the modal asks how it's going: nothing yet, then the video, or that its time ran out" do
    video = Topic::Animation.create!(topic: topics(:papers), user: users(:mariano))

    get animation_url(video), as: :turbo_stream
    assert_response :no_content

    travel Topic::Animation::LIMIT + 1.second
    get animation_url(video), as: :turbo_stream

    assert_response :success
    assert video.reload.failed?
    assert_select "turbo-stream[action=replace][target^=animation-body-] .animation-failed", "El video tardó demasiado y se canceló. No gastó ninguno de los tuyos; probá de nuevo."
    assert_select "turbo-stream textarea[name=instructions]"
    assert_select "turbo-stream .animation-left", "5 de 5 este mes"
  end

  test "a video that got stuck doesn't keep the card's page waiting, and another can be asked for" do
    stuck = Topic::Animation.create!(topic: topics(:papers), user: users(:mariano), created_at: (Topic::Animation::LIMIT + 1.minute).ago)

    get topic_url(topics(:papers))

    assert_select ".animation-body .animation-working", count: 0
    assert_select ".animation-body .animation-failed"
    assert stuck.reload.failed?

    assert_enqueued_with(job: Topic::AnimationJob) do
      post topic_animations_url(topics(:papers)), as: :turbo_stream
    end
    assert_select "turbo-stream .animation-working"
  end

  test "every way a video fails has its words" do
    %w[ script voice late error ].each do |failure|
      Topic::Animation.where(topic: topics(:papers)).delete_all
      Topic::Animation.create!(topic: topics(:papers), user: users(:mariano), status: :failed, failure: failure)

      get topic_url(topics(:papers))

      assert_select ".animation-body .animation-failed", I18n.t("topics.animations.failed.#{failure}")
    end
  end

  test "a video being made isn't put aside nor put on the card" do
    video = Topic::Animation.create!(topic: topics(:papers), user: users(:mariano))

    delete animation_url(video), as: :turbo_stream
    assert video.reload.working?
    assert_select "turbo-stream .animation-working"

    patch animation_url(video)
    assert video.reload.working?
    assert_not_kind_of Block::Animation, topics(:papers).blocks.first
  end

  test "the job makes the video, and one deleted before it ran is nothing to make" do
    video = Topic::Animation.create!(topic: topics(:papers), user: users(:mariano))
    gone = Topic::Animation.create!(topic: topics(:people), user: users(:mariano))
    Topic::AnimationJob.perform_later(video)
    Topic::AnimationJob.perform_later(gone)
    gone.delete

    with_claude_answering(Anthropic::Errors::APITimeoutError.new(url: URI("https://api.anthropic.com"))) do
      assert_nothing_raised { perform_enqueued_jobs }
    end

    assert video.reload.failed?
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

  test "a video that failed leaves what was asked in the field, to ask again" do
    Topic::Animation.create!(topic: topics(:papers), user: users(:mariano), status: :failed, failure: "voice", instructions: "Contalo corto")

    get topic_url(topics(:papers))

    assert_select ".animation-body textarea[name=instructions]", "Contalo corto"
  end

  test "the answer to one card's video never lands in another card's modal" do
    get topic_url(topics(:people))
    assert_select "#animation-body-#{topics(:people).id}"

    post topic_animations_url(topics(:papers)), as: :turbo_stream
    assert_select "turbo-stream[target='animation-body-#{topics(:papers).id}']"
    assert_select "turbo-stream[target='animation-body-#{topics(:people).id}']", count: 0
  end

  test "on a development machine the modal still asks once the month's are used up, and says why" do
    Topic::Animation::PER_MONTH.times { Topic::Animation.create!(topic: topics(:people), user: users(:mariano), status: :accepted) }

    get topic_url(topics(:papers))
    assert_select ".animation-body textarea[name=instructions]", count: 0
    assert_select ".animation-body .animation-note", "Ya hiciste los 5 videos de este mes. El mes que viene podés hacer más."

    Rails.configuration.x.unlimited_videos = true
    get topic_url(topics(:papers))
    assert_select ".animation-body textarea[name=instructions]"
    assert_select ".animation-body .animation-left", "0 de 5 este mes"
    assert_select ".animation-body .animation-note", "Ya hiciste los 5 de este mes. Acá, en desarrollo, podés seguir haciendo."
    assert_select "#animation-modal button[form=animation-ask]", "Hacer el video"

    assert_enqueued_with(job: Topic::AnimationJob) do
      post topic_animations_url(topics(:papers)), as: :turbo_stream
    end
    assert_select "turbo-stream .animation-working"
  ensure
    Rails.configuration.x.unlimited_videos = nil
  end

  test "someone else's video can't be touched" do
    video = ready_video(users(:ana))

    patch animation_url(video)

    assert_response :not_found
    assert video.reload.ready?
  end
end
