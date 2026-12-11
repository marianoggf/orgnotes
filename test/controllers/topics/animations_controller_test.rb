require "test_helper"

class Topics::AnimationsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup { sign_in_as users(:mariano) }

  LIMIT = "Llegaste a los 10 créditos de este mes. ¿Querés más? Escribile a Mariano. No son gratis, pero si esto te resulta útil te da más " \
    "con gusto: lo único que pide es tu opinión para mejorarlo."

  def ready_video(user = users(:mariano))
    Topic::Animation.create!(topic: topics(:papers), user: user, status: :ready,
      script: { "scenes" => [ { "technique" => "phrase", "says" => "Hola.", "text" => "Hola", "start" => 0.0, "length" => 2.0 } ], "length" => 2.0 }).tap do |video|
      video.audio.attach(io: StringIO.new("RIFF"), filename: "video.wav", content_type: "audio/wav")
    end
  end

  test "the card's form has the button and its modal, which says nothing of the month's limit while some are left" do
    get topic_url(topics(:papers))
    follow_redirect!

    assert_select "button.show-video .beta-badge", "Beta"
    assert_select "#animation-modal .animation-body textarea[name=instructions]"
    assert_select ".animation-body", text: /crédito/, count: 0
    assert_select ".animation-body .animation-none-left", count: 0
    assert_select "#animation-ask .animation-cost + textarea[name=instructions]"
    assert_select ".animation-body .animation-cost strong", "Esto no es gratis."
  end

  test "the month's limit is ten" do
    assert_equal 10, Topic::Animation::PER_MONTH
  end

  test "before asking, the modal says what the video is and what comes next, and that it's a beta, with what to keep in mind folded under it, right over the field" do
    get topic_url(topics(:papers))
    follow_redirect!

    assert_select ".animation-body .animation-what", "Claude resume esta tarjeta en un video corto, con una voz que lo cuenta y música." do
      assert_select "svg.claude-mark"
    end
    assert_select ".animation-body .animation-about p", "Lo ves antes de ponerlo en la tarjeta. Una vez ahí, al editarla lo movés adonde quieras."
    assert_select ".animation-body .animation-about > details.animation-beta:last-child:not([open])" do
      assert_select "summary", "Beta Qué tener en cuenta"
      assert_select "li", 5
      assert_select "li:first-child",
        "La voz es gratuita y suena a computadora. Si el video te sirve, contáselo a Mariano: se puede pasar a una voz " \
        "más natural, paga, como la de los videos de las preguntas frecuentes."
      assert_select "li", "La música no se elige, y todavía no tiene subtítulos."
    end
    assert_select ".animation-body .animation-about + form#animation-ask"
    assert_select ".animation-body", text: /Es una prueba/, count: 0
  end

  test "while it's made the modal says the app tells them when it's there" do
    Topic::Animation.create!(topic: topics(:papers), user: users(:mariano))

    get topic_url(topics(:papers))
    follow_redirect!

    assert_select ".animation-working .animation-note", /la app te avisa cuando esté/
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
    follow_redirect!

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
  end

  test "a video that got stuck doesn't keep the card's form waiting, and another can be asked for" do
    stuck = Topic::Animation.create!(topic: topics(:papers), user: users(:mariano), created_at: (Topic::Animation::LIMIT + 1.minute).ago)

    get topic_url(topics(:papers))
    follow_redirect!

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
      follow_redirect!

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

  test "a change still asks with none left on a development machine, without saying what it spends" do
    ready_video
    (Topic::Animation::PER_MONTH - 1).times { Topic::Animation.create!(topic: topics(:people), user: users(:mariano), status: :accepted) }
    Rails.configuration.x.unlimited_videos = true

    get topic_url(topics(:papers))
    follow_redirect!

    assert_select ".animation-change", text: /crédito/, count: 0
    assert_select ".animation-change button", "Cambiar el video"
    assert_select ".animation-body .animation-none-left", count: 0
  ensure
    Rails.configuration.x.unlimited_videos = nil
  end

  test "none is made once the month's are used up" do
    Topic::Animation::PER_MONTH.times { Topic::Animation.create!(topic: topics(:papers), user: users(:mariano), status: :accepted) }

    assert_no_enqueued_jobs do
      post topic_animations_url(topics(:papers)), as: :turbo_stream
    end
    assert_select "turbo-stream .animation-none-left", LIMIT
    assert_select "turbo-stream button[form=animation-ask]", count: 0
  end

  test "the ready video goes first on the card" do
    video = ready_video

    patch animation_url(video)

    assert_redirected_to topic_url(topics(:papers))
    assert_instance_of Block::Animation, topics(:papers).blocks.first
    assert video.reload.accepted?
    follow_redirect!
    follow_redirect!
    assert_select "#blocks > form.part:first-child[data-type=animation]"
  end

  test "the video has what the voice says as subtitles, off to begin with, with a button for how they look, in the modal and on the card" do
    video_on_card

    get topic_url(topics(:papers))
    follow_redirect!

    [ ".animation-body", ".card-part" ].each do |where|
      assert_select "#{where} .card-video[data-subtitles=off][data-subtitle-look=white_on_black_50]" do
        assert_select ".card-video-subtitles span[data-from='0.0'][data-to='2.0']", "Hola."
        assert_select ".intro-video-bar button.card-video-cc[aria-pressed=false][aria-label=Subtítulos]", "CC"
        assert_select ".intro-video-bar .card-video-cc + button.card-video-look[aria-label='Subtítulos: texto blanco sobre negro al 50%'] span", "Aa"
        assert_select ".card-video-look" do |buttons|
          buttons.each do |button|
            assert_equal %w[ white_on_black_75 white_on_black_50 white_on_grey white_on_black_25 white_outlined white black_on_white black_outlined black ],
              JSON.parse(button["data-looks"]).keys
          end
        end
      end
    end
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
    follow_redirect!

    assert_select ".animation-body textarea[name=instructions]", "Contalo corto"
  end

  test "the answer to one card's video never lands in another card's modal" do
    get topic_url(topics(:people))
    follow_redirect!
    assert_select "#animation-body-#{topics(:people).id}"

    post topic_animations_url(topics(:papers)), as: :turbo_stream
    assert_select "turbo-stream[target='animation-body-#{topics(:papers).id}']"
    assert_select "turbo-stream[target='animation-body-#{topics(:people).id}']", count: 0
  end

  test "on a development machine the modal still asks once the month's are used up, not saying that they ran out" do
    Topic::Animation::PER_MONTH.times { Topic::Animation.create!(topic: topics(:people), user: users(:mariano), status: :accepted) }

    get topic_url(topics(:papers))
    follow_redirect!
    assert_select ".animation-body textarea[name=instructions]", count: 0
    assert_select ".animation-body .animation-none-left", LIMIT

    Rails.configuration.x.unlimited_videos = true
    get topic_url(topics(:papers))
    follow_redirect!
    assert_select ".animation-body textarea[name=instructions]"
    assert_select ".animation-body", text: /crédito/, count: 0
    assert_select ".animation-body .animation-none-left", count: 0
    assert_select "#animation-modal button[form=animation-ask]", "Hacer el video"

    assert_enqueued_with(job: Topic::AnimationJob) do
      post topic_animations_url(topics(:papers)), as: :turbo_stream
    end
    assert_select "turbo-stream .animation-working"
  ensure
    Rails.configuration.x.unlimited_videos = nil
  end

  # --- A card has one video (decision 95) ---

  def video_on_card
    ready_video.tap(&:accept)
  end

  test "a card that has its video shows it in the modal, to ask for a change of it or to remove it after asking" do
    video_on_card

    get topic_url(topics(:papers))
    follow_redirect!

    assert_select ".animation-body .animation-has", /Esta tarjeta ya tiene su video/
    assert_select ".animation-body .card-video"
    assert_select ".animation-body form.animation-change[action='#{topic_animations_path(topics(:papers))}']" do
      assert_select "textarea[name=instructions][required]"
      assert_select "input[name=based_on_id]", count: 0
    end
    assert_select ".animation-body #animation-ask", count: 0
    assert_select ".animation-change", text: /crédito/, count: 0
    assert_select ".animation-change .animation-cost + textarea[name=instructions]"
    assert_select ".animation-change .animation-cost", /Esto no es gratis\. Cada video, y cada cambio/
    assert_select ".animation-body button[data-modal-id-param=animation-delete-modal]", "Eliminarlo y hacer uno nuevo"
    assert_select "dialog#animation-delete-modal" do
      assert_select "p", /lo recuperás desde el historial/
      assert_select "form[action='#{topic_card_video_path(topics(:papers))}'] input[name=_method][value=delete]"
      assert_select "form[action='#{topic_card_video_path(topics(:papers))}'] button[data-action='modal#close']", "Eliminar"
    end
  end

  test "a change of the card's video is seen first, and put on the card it takes the place of the one there" do
    video_on_card
    change = ready_video

    get topic_url(topics(:papers))
    follow_redirect!
    assert_select ".animation-body .animation-note", "Si lo ponés en la tarjeta, reemplaza al video que ya tiene, en el mismo lugar."
    assert_select ".animation-body form[action='#{animation_path(change)}'] button", "Reemplazar el de la tarjeta"

    patch animation_url(change)
    assert_equal [ change.audio.blob ], topics(:papers).blocks.reload.grep(Block::Animation).map(&:audio)
  end

  test "a change of the card's video that failed leaves the card's in the modal, with what happened and what was asked" do
    video_on_card
    Topic::Animation.create!(topic: topics(:papers), user: users(:mariano), status: :failed, failure: "voice", instructions: "Ponelo al día")

    get topic_url(topics(:papers))
    follow_redirect!

    assert_select ".animation-body .animation-failed", "No se pudo grabar la voz del video. No gastó ninguno de los tuyos; probá de nuevo. La tarjeta sigue con su video."
    assert_select ".animation-body .card-video"
    assert_select ".animation-body .animation-change textarea[name=instructions]", "Ponelo al día"
  end

  test "once there's a video to see, the modal ends with the line to tell Mariano how it came out; before, it doesn't" do
    get topic_url(topics(:papers))
    follow_redirect!
    assert_select ".animation-body .animation-feedback", count: 0

    video = ready_video
    get topic_url(topics(:papers))
    follow_redirect!
    assert_select ".animation-body .card-video ~ details.animation-feedback" do
      assert_select "summary", "¿El video salió raro, o se te ocurre cómo mejorarlo? Contale a Mariano"
      assert_select "form[action='#{topic_animation_feedback_path(topics(:papers))}'] textarea[name=comment][required]"
    end

    video.accept
    get topic_url(topics(:papers))
    follow_redirect!
    assert_select ".animation-body .card-video ~ details.animation-feedback"

    Topic::Animation.create!(topic: topics(:papers), user: users(:mariano))
    get topic_url(topics(:papers))
    follow_redirect!
    assert_select ".animation-body .animation-feedback", count: 0
  end

  test "someone else's video can't be touched" do
    video = ready_video(users(:ana))

    patch animation_url(video)

    assert_response :not_found
    assert video.reload.ready?
  end
end
