require "test_helper"

class AnimationNoticesControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup { sign_in_as users(:mariano) }

  def video(**attributes)
    Topic::Animation.create!(topic: topics(:papers), user: users(:mariano), **attributes)
  end

  def ready_video(**attributes)
    video(status: :ready, script: { "scenes" => [ { "technique" => "phrase", "says" => "Hola.", "text" => "Hola", "start" => 0.0, "length" => 2.0 } ], "length" => 2.0 }, **attributes).tap do |ready|
      ready.audio.attach(io: StringIO.new("RIFF"), filename: "video.wav", content_type: "audio/wav")
    end
  end

  test "with no video there's no notice, only where it would go" do
    get root_url

    assert_select "#animation-notices"
    assert_select "#animation-notices .video-notice", count: 0
    assert_select "#animation-notices [data-controller=animation]", count: 0
  end

  test "a video being made follows the user to every page, and each page asks how it's going" do
    going = video

    [ root_url, edit_topic_url(topics(:papers).edit_draft), edit_topic_url(topics(:people).edit_draft), faq_url, settings_url ].each do |page|
      get page

      assert_select "#animation-notices .video-notice.is-working", 1, page
      assert_select ".video-notice strong", "Haciendo el video…"
      assert_select ".video-notice a.video-notice-card[href='#{topic_path(topics(:papers), anchor: "animation-modal")}']", "Papeles"
      assert_select ".video-notice .video-notice-close", count: 0
      assert_select ".video-notice.is-fresh", count: 0
      assert_select "#animation-notices [data-controller=animation]" do |asking|
        assert_equal animation_notices_path(state: "#{going.id}working"), asking.first["data-animation-url-value"]
        assert_in_delta Topic::Animation::LIMIT.to_i, asking.first["data-animation-left-value"].to_i, 2
      end
    end
  end

  test "nobody else sees it, nor someone signed out" do
    video

    sign_in_as users(:ana)
    get root_url
    assert_select ".video-notice", count: 0

    delete session_url
    get new_session_url
    assert_select "#animation-notices", count: 0
  end

  test "a video that's ready says so, with the way to see it and to close the notice" do
    ready = ready_video

    get root_url

    assert_select ".video-notice.is-ready strong", "Tu video está listo"
    assert_select ".video-notice a.video-notice-act[href='#{topic_path(topics(:papers), anchor: "animation-modal")}']", "Verlo"
    assert_select ".video-notice form[action='#{animation_notice_path(ready)}'] input[name=_method][value=delete]"
    assert_select ".video-notice button.video-notice-close[aria-label='Cerrar el aviso']"
    assert_select "#animation-notices [data-controller=animation]", count: 0
  end

  test "a video that failed says why in a few words, and asks again with what was asked" do
    video(status: :failed, failure: "late", instructions: "Contalo corto")

    get root_url

    assert_select ".video-notice.is-failed[role=alert] strong", "El video tardó demasiado"
    assert_select ".video-notice form[action='#{topic_animations_path(topics(:papers))}']" do
      assert_select "input[name=instructions][value='Contalo corto']"
      assert_select "input[name=based_on_id]", count: 0
      assert_select "button", "Probar de nuevo"
    end
    assert_select ".video-notice a.video-notice-why[href='#{topic_path(topics(:papers), anchor: "animation-modal")}']", "Ver qué pasó"
    assert_select ".video-notice .video-notice-close"
  end

  test "every way a video fails has its words in the notice" do
    %w[ script voice late error ].each do |failure|
      Topic::Animation.delete_all
      video(status: :failed, failure: failure)

      get root_url

      assert_select ".video-notice.is-failed strong", I18n.t("topics.animations.notices.failed.#{failure}")
    end
  end

  test "a change that failed asks again for a change of the same video" do
    shown = ready_video(seen_at: Time.current)
    video(status: :failed, failure: "script", based_on: shown, instructions: "Más corto")

    get root_url

    assert_select ".video-notice", 1
    assert_select ".video-notice form[action='#{topic_animations_path(topics(:papers))}'] input[name=based_on_id][value='#{shown.id}']"
  end

  test "with none left this month a failed one can't be asked again from the notice" do
    Topic::Animation::PER_MONTH.times { video(topic: topics(:people), status: :accepted) }
    video(status: :failed, failure: "voice")

    get root_url

    assert_select ".video-notice.is-failed"
    assert_select ".video-notice form[action='#{topic_animations_path(topics(:papers))}']", count: 0
    assert_select ".video-notice a.video-notice-why"
  end

  test "asking again from the notice makes the video, and the answer is the notice and that card's modal alone" do
    video(status: :failed, failure: "voice", instructions: "Contalo corto")

    assert_enqueued_with(job: Topic::AnimationJob) do
      post topic_animations_url(topics(:papers)), params: { instructions: "Contalo corto" }, as: :turbo_stream
    end

    assert_equal "Contalo corto", Topic::Animation.last.instructions
    assert_select "turbo-stream[action=replace][target=animation-notices] .video-notice.is-working.is-fresh", 1
    assert_select "turbo-stream[action=replace][target='animation-body-#{topics(:papers).id}'] .animation-working"
    assert_select "turbo-stream", 2
  end

  test "the page asking how it's going gets nothing while nothing changed, and the notice once something did" do
    going = video
    state = "#{going.id}working"

    get animation_notices_url(state: state), as: :turbo_stream
    assert_response :no_content

    going.update!(status: :ready, script: { "scenes" => [], "length" => 1.0 })
    get animation_notices_url(state: state), as: :turbo_stream

    assert_response :success
    assert_select "turbo-stream[action=replace][target=animation-notices] .video-notice.is-ready.is-fresh strong", "Tu video está listo"
  end

  test "a video past its time is told as failed to the page that asks, never left as being made" do
    stuck = video
    travel Topic::Animation::LIMIT + 1.second

    get animation_notices_url(state: "#{stuck.id}working"), as: :turbo_stream

    assert stuck.reload.failed?
    assert_select "turbo-stream .video-notice.is-failed strong", "El video tardó demasiado"
    assert_select "turbo-stream [data-controller=animation]", count: 0
  end

  test "closing a notice takes it away for good, and the video stays as it was" do
    ready = ready_video

    delete animation_notice_url(ready), as: :turbo_stream

    assert_select "turbo-stream[action=replace][target=animation-notices] .video-notice", count: 0
    assert ready.reload.ready?
    assert ready.seen_at
    get root_url
    assert_select ".video-notice", count: 0
    get topic_url(topics(:papers))
    follow_redirect!
    assert_select ".animation-body .card-video"
  end

  test "the notice of one being made can't be closed, nor someone else's" do
    going = video
    delete animation_notice_url(going), as: :turbo_stream
    assert_select "turbo-stream .video-notice.is-working"

    theirs = video(user: users(:ana), status: :failed, failure: "late")
    delete animation_notice_url(theirs), as: :turbo_stream
    assert_response :not_found
    assert_nil theirs.reload.seen_at
  end

  test "putting the video on the card or aside ends its notice" do
    ready = ready_video
    delete animation_url(ready), as: :turbo_stream
    assert_select "turbo-stream[target=animation-notices] .video-notice", count: 0

    ready = ready_video
    patch animation_url(ready)
    follow_redirect!
    assert_select ".video-notice", count: 0
  end
end
