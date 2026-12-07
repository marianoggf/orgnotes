require "test_helper"
require "turbo/broadcastable/test_helper"

class Topic::AnimationTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper
  include Turbo::Broadcastable::TestHelper
  include Rails.application.routes.url_helpers
  include ActionDispatch::TestProcess::FixtureFile

  SCRIPT = {
    "scenes" => [
      { "technique" => "cover", "says" => "Estos son los papeles de la sociedad.", "title" => "Papeles", "subtitle" => "Lo que firmamos" },
      { "technique" => "photo", "says" => "Acá está el acta, ya firmada.", "picture" => 1, "caption" => "El acta firmada" },
      { "technique" => "list", "says" => "Quedan dos cosas por hacer.", "items" => [ "Firmar el acta", "Pedir la copia" ] },
      { "technique" => "closing", "says" => "Eso es todo por ahora.", "text" => "Hasta la próxima" }
    ]
  }.freeze

  def animation(**attributes)
    Topic::Animation.create!(topic: topics(:papers), user: users(:mariano), **attributes)
  end

  def written(script = SCRIPT)
    claude_message(:end_turn, { type: "text", text: script.to_json })
  end

  def make(animation, *responses)
    fake = FakeClaude.new(responses)
    animation.define_singleton_method(:client) { fake }
    with_piper_saying { |said, given| animation.make; yield fake, said, given if block_given? }
  end

  test "each user asks for ten a month, and a video that failed doesn't count" do
    travel_to Time.zone.local(2026, 12, 10) do
      animation(created_at: 1.month.ago)
      3.times { animation }
      animation(status: :failed, failure: "script")
      animation(status: :discarded, failure: "late")
      animation(user: users(:ana))

      assert_equal 7, Topic::Animation.remaining_for(users(:mariano))
      assert_equal 9, Topic::Animation.remaining_for(users(:ana))
      7.times { animation }
      assert_equal 0, Topic::Animation.remaining_for(users(:mariano))
    end
  end

  test "the modal shows the user's last video of the card that isn't on it or put aside" do
    ready = animation(status: :ready)
    animation(status: :accepted)
    animation(user: users(:ana))

    assert_equal ready, Topic::Animation.current(topics(:papers), users(:mariano))
    ready.discarded!
    assert_nil Topic::Animation.current(topics(:papers), users(:mariano))
  end

  test "Claude is told to say what the instructions ask in their words, even when it's personal" do
    make(animation(instructions: "Contá que Ernesto es zurdo"), written) do |fake, _said|
      prompt = fake.requests.first[:system_]
      assert_includes prompt, "never leave it out, soften it or swap a word of theirs for a gentler one, even when it's personal or sensitive"
      assert_includes prompt, "their sexual orientation"
      assert_includes prompt, %(When they say "contá que…", that's a fact to say)
    end
  end

  test "Claude writes the script from the card and the instructions, and Piper says it, one scene after the other" do
    video = animation(instructions: "  Contalo corto  ")

    make(video, written) do |fake, said|
      request = fake.requests.first
      assert_equal AiModel.id, request[:model]
      assert_equal :json_schema, request[:output_config][:format][:type]
      asked = request[:messages].first[:content].last[:text]
      assert_includes asked, "Papeles"
      assert_includes asked, "1. photo.jpg"
      assert_includes asked, "The user's instructions:\nContalo corto"
      assert_includes request[:system_], "What they tell you there (a nickname, a fact, a detail the card doesn't have) is theirs to give"
      assert_equal SCRIPT["scenes"].map { |scene| scene["says"] }, said
    end

    assert video.reload.ready?
    assert video.audio.attached?
    scenes = video.script["scenes"]
    assert_equal %w[ cover photo list closing ], scenes.map { |scene| scene["technique"] }
    assert_equal active_storage_blobs(:photo).id, scenes.second["picture"], "a photo keeps its picture's file"
    assert_equal 0.0, scenes.first["start"]
    assert_equal scenes.first["length"], scenes.second["start"]
    assert_in_delta 0.4 + 0.7 + 0.9, scenes.first["length"], 0.01, "silence before, seven words, silence after"
    assert_in_delta scenes.sum { |scene| scene["length"] }, video.script["length"], 0.01
  end

  test "Claude reads the card's files before the card: told they're part of it, and never to guess one it wasn't shown" do
    documents = topics(:papers).blocks.create!(type: "Block::Document")
    documents.update!(new_files: [ fixture_file_upload("acta.pdf", "application/pdf"), fixture_file_upload("nota.docx", Topic::Animation::Files::WORD) ])

    make(animation, written) do |fake|
      request = fake.requests.first
      acta, pdf, nota, word, photo, picture, asked = request[:messages].first[:content]

      assert_equal [ %(Document "acta.pdf":), %(Document "nota.docx":), %(Picture 1, "photo.jpg":) ], [ acta, nota, photo ].pluck(:text)
      assert_equal [ "document", "image" ], [ pdf, picture ].pluck(:type)
      assert_includes word[:text], "El alquiler vence el 12 de marzo."
      assert_includes asked[:text], "Papeles"
      assert_includes request[:system_], "The card's files are part of the card."
      assert_includes request[:system_], "you know only by its name: never guess what's in it"
    end
  end

  test "when Claude doesn't take the card's files, the script is written from the card alone" do
    video = animation
    refused = Anthropic::Errors::BadRequestError.new(
      url: URI("https://api.anthropic.com"), status: 400, headers: {}, body: nil, request: nil, response: nil, message: "A maximum of 600 PDF pages may be provided."
    )

    make(video, refused, written) do |fake|
      assert_equal [ "text", "image", "text" ], fake.requests.first[:messages].first[:content].pluck(:type)
      assert_equal [ "text" ], fake.requests.second[:messages].first[:content].pluck(:type)
      assert_includes fake.requests.second[:messages].first[:content].first[:text], "1. photo.jpg"
    end
    assert video.reload.ready?

    plain = animation(topic: topics(:people))
    make(plain, refused)
    assert plain.reload.failed?, "with no files in it, there's nothing to leave out"
  end

  test "a script that isn't valid goes back to Claude with what's wrong, and a failed video isn't counted" do
    video = animation
    wrong = { "scenes" => [ { "technique" => "dance", "says" => "Hola" } ] }

    make(video, written(wrong), written) do |fake|
      fixing = fake.requests.second[:messages].last[:content]
      assert_includes fixing, "Write 3 to 8 scenes"
      assert_includes fixing, "\"dance\" isn't a technique"
    end
    assert video.reload.ready?

    other = animation
    make(other, *Array.new(Topic::Animation::TRIES) { written(wrong) })
    assert other.reload.failed?
    assert_equal "script", other.failure
    assert_not_includes Topic::Animation.counted, other
    other.discarded!
    assert_not_includes Topic::Animation.counted, other, "nor once the next one puts it aside"
  end

  test "a voice that fails leaves the video failed" do
    video = animation
    fake = FakeClaude.new([ written ])
    video.define_singleton_method(:client) { fake }

    with_piper_saying(error: Topic::Animation::Voice::Error.new("Piper isn't installed")) { video.make }

    assert video.reload.failed?
    assert_equal "voice", video.failure
  end

  test "a change is asked for with the video it changes, each photo by its number" do
    first = animation
    make(first, written)
    change = animation(based_on: first, instructions: "Sin la foto")

    make(change, written) do |fake|
      asked = fake.requests.first[:messages].first[:content].last[:text]
      assert_includes asked, "to change as the instructions say"
      assert_includes asked, %("picture":1)
      assert_not_includes asked, %("start")
    end
  end

  test "accepted, the video goes first on the card, as one version of it" do
    video = animation
    make(video, written)
    card = topics(:papers)
    before = card.blocks.map(&:id)

    card.keep_version(user: nil)
    assert_difference -> { card.versions.count }, 1 do
      video.accept
    end

    card.blocks.reset
    block = card.blocks.first
    assert_instance_of Block::Animation, block
    assert_equal before, card.blocks.drop(1).map(&:id)
    assert_equal video.audio.blob, block.audio
    assert_includes block.files.blobs, active_storage_blobs(:photo)
    assert video.reload.accepted?
    assert_equal "Animation", card.versions.last.blocks.first["type"].demodulize
  end

  # --- A card has one video (decision 95) ---

  test "put on a card that has its video, the new one takes its place, where it was" do
    card = topics(:papers)
    first = animation
    make(first, written)
    first.accept
    Topic::Animation.on_card(card).move_to(2)
    order = card.blocks.reload.map(&:id)

    second = animation
    make(second, written)
    assert_difference -> { card.versions.count }, 1 do
      second.accept
    end

    videos = card.blocks.reload.select { |block| block.is_a?(Block::Animation) }
    assert_equal [ second.audio.blob ], videos.map(&:audio)
    assert_equal 1, card.blocks.index(videos.first), "second, where the first one was"
    assert_equal order.size, card.blocks.size
    assert_equal videos.first, Topic::Animation.on_card(card)
  end

  test "a video asked for while the card has one is a change of the card's" do
    first = animation
    make(first, written)
    first.accept
    topics(:papers).blocks.reset

    make(animation(instructions: "Ponelo al día"), written) do |fake|
      asked = fake.requests.first[:messages].first[:content].last[:text]
      assert_includes asked, "The video's script so far, to change as the instructions say"
      assert_includes asked, %("caption":"El acta firmada")
      assert_includes asked, %("picture":1)
      assert_not_includes asked, %("audio")
      assert_not_includes asked, %("start")
    end

    make(animation(topic: topics(:people)), written) do |fake|
      assert_not_includes fake.requests.first[:messages].first[:content].last[:text], "script so far", "a card with no video: from nothing"
    end
  end

  test "the card's video is removed as one version of the card, to get back from its history, and what was asked of it is put aside" do
    card = topics(:papers)
    first = animation
    make(first, written)
    first.accept
    failed = animation(status: :failed, failure: "voice", instructions: "Más corto")
    card.reload

    assert_difference -> { card.versions.count }, 1 do
      Topic::Animation.remove_from(card, users(:mariano))
    end

    assert_nil Topic::Animation.on_card(card.reload)
    assert failed.reload.discarded?
    assert first.reload.accepted?, "it was made: it still counts as one of the month's"
    assert first.audio.attached?

    draft = card.edit_draft
    assert draft.go_back_to(card.versions.active.last(2).first)
    assert_equal first.audio.blob, Topic::Animation.on_card(card.reload).audio
  end

  test "the script is a summary of the card, and its closing only thanks for watching" do
    make(animation, written) do |fake|
      prompt = fake.requests.first[:system_]
      assert_includes prompt, "The video is a summary of the card"
      assert_includes prompt, "Este es el resumen de la tarjeta"
      assert_includes prompt, %(a variation of "Gracias por ver este video")
      assert_includes prompt, "no offer of help"
      assert_includes prompt, "- closing: the last scene: a short thank you for watching."
    end
  end

  test "the screen leans away from what the voice says, since it's in the subtitles, without being bound to" do
    make(animation, written) do |fake|
      prompt = fake.requests.first[:system_]
      assert_includes prompt, "What the voice says can also be read, as subtitles, so the screen needn't repeat it."
      assert_includes prompt, "Take this as a leaning, not a rule"
    end
  end

  # --- No video stays being made for ever (decision 93) ---

  # A Claude that does something before it answers, to make things happen while the video is made.
  def claude_that(response = written, &before)
    fake = FakeClaude.new([ response ])
    fake.define_singleton_method(:create) { |**params| before.call; super(**params) }
    fake
  end

  def make_with(animation, fake)
    animation.define_singleton_method(:client) { fake }
    with_piper_saying { animation.make }
  end

  test "whatever goes wrong while it's made leaves the video failed, never being made, and doesn't count" do
    video = animation
    make_with(video, FakeClaude.new([ TypeError.new("no implicit conversion of nil into String") ]))

    assert video.reload.failed?
    assert_equal "error", video.failure
    assert_not_includes Topic::Animation.counted, video

    voiceless = animation
    fake = FakeClaude.new([ written ])
    voiceless.define_singleton_method(:client) { fake }
    with_piper_saying(error: RuntimeError.new("Piper blew up")) { voiceless.make }

    assert voiceless.reload.failed?
    assert_equal "error", voiceless.failure
  end

  test "Claude not answering in time leaves it failed" do
    video = animation
    make_with(video, FakeClaude.new([ Anthropic::Errors::APITimeoutError.new(url: URI("https://api.anthropic.com")) ]))

    assert video.reload.failed?
    assert_equal "script", video.failure
  end

  test "Claude gets what's left of the video's time to answer, three minutes at most, and isn't asked many times over" do
    fresh = animation
    make(fresh, written) do |fake|
      options = fake.requests.first[:request_options]
      assert_in_delta Topic::Animation::ANSWER.to_f, options[:timeout], 1
      assert_equal 1, options[:max_retries]
    end

    old = animation(created_at: (Topic::Animation::LIMIT - 30.seconds).ago)
    make(old, written) do |fake|
      assert_operator fake.requests.first[:request_options][:timeout], :<=, 30
    end
    assert old.reload.ready?
  end

  test "a video whose time ran out before it was made isn't made, and Claude isn't asked" do
    video = animation(created_at: (Topic::Animation::LIMIT + 1.second).ago)

    make(video, written) do |fake, said|
      assert_empty fake.requests
      assert_empty said
    end

    assert video.reload.failed?
    assert_equal "late", video.failure
  end

  test "the time running out while it's made is why it failed, whatever the error was" do
    video = animation
    make_with(video, claude_that(RuntimeError.new("the connection broke")) { travel Topic::Animation::LIMIT + 1.second })

    assert_equal "late", video.reload.failure
  end

  test "the time running out between Claude's tries stops it" do
    video = animation
    wrong = written({ "scenes" => [] })
    fake = FakeClaude.new([ wrong, written ])
    later = -> { travel Topic::Animation::LIMIT + 1.second }
    fake.define_singleton_method(:create) { |**params| super(**params).tap { later.call } }

    make_with(video, fake)

    assert_equal 1, fake.requests.size
    assert_equal "late", video.reload.failure
  end

  test "the voice gets what's left of the video's time for each sentence, a minute and a half at most" do
    fresh = animation
    make(fresh, written) { |_fake, _said, given| assert_equal [ Topic::Animation::Voice::SENTENCE ] * 4, given }

    old = animation(created_at: (Topic::Animation::LIMIT - 40.seconds).ago)
    make(old, written) { |_fake, _said, given| given.each { |seconds| assert_operator seconds, :<=, 40 } }
    assert old.reload.ready?
  end

  test "one still being made after its time is given up on as soon as anyone looks, and doesn't count" do
    travel_to Time.zone.local(2026, 12, 10, 12) do
      stuck = animation(created_at: (Topic::Animation::LIMIT + 1.second).ago)
      going = animation(topic: topics(:people), created_at: (Topic::Animation::LIMIT - 1.second).ago)

      assert_equal 9, Topic::Animation.remaining_for(users(:mariano)), "only the one still in time counts"
      assert stuck.reload.failed?
      assert_equal "late", stuck.failure
      assert going.reload.working?

      travel 2.seconds
      shown = Topic::Animation.current(topics(:people), users(:mariano))
      assert_equal going, shown
      assert shown.failed?
      assert_equal 10, Topic::Animation.remaining_for(users(:mariano))
    end
  end

  test "a video given up on while it was being made stays failed, and what was made for it is dropped" do
    video = animation
    make_with(video, claude_that { Topic::Animation.where(id: video.id).update_all(status: "failed", failure: "late") })

    assert video.reload.failed?
    assert_equal "late", video.failure
    assert_not video.audio.attached?
    assert_nil video.script
  end

  test "a video already made, failed or put aside isn't made again by a job that runs twice" do
    %i[ failed accepted discarded ].each do |status|
      video = animation(status: status)

      make(video, written) do |fake, said|
        assert_empty fake.requests, "#{status}: Claude isn't asked"
        assert_empty said
      end
      assert_equal status.to_s, video.reload.status
    end
  end

  test "a video deleted while it was being made ends without an error" do
    video = animation

    assert_nothing_raised do
      make_with(video, claude_that { Topic::Animation.where(id: video.id).delete_all })
    end
    assert_not Topic::Animation.exists?(video.id)
  end

  test "the modal is told about the video the user is on now, not the one that was being made" do
    old = animation(created_at: (Topic::Animation::LIMIT + 1.second).ago)
    newer = animation(status: :ready, script: { "scenes" => [ { "technique" => "phrase", "says" => "Hola.", "text" => "Hola", "start" => 0.0, "length" => 2.0 } ], "length" => 2.0 })
    newer.audio.attach(io: StringIO.new("RIFF"), filename: "video.wav", content_type: "audio/wav")

    streams = capture_turbo_stream_broadcasts([ users(:mariano), topics(:papers), :animation ]) { make(old, written) }

    assert_equal 1, streams.size
    assert_equal [ "replace", "animation-body-#{topics(:papers).id}" ], [ streams.first["action"], streams.first["target"] ]
    body = streams.first.to_html
    assert_includes body, "card-video"
    assert_not_includes body, "animation-failed"
  end

  test "asking makes one video at a time for a user on a card, and none once the month's are used up" do
    first = Topic::Animation.ask(topics(:papers), users(:mariano), instructions: "Corto")

    assert first.working?
    assert_enqueued_with job: Topic::AnimationJob, args: [ first ]
    assert_nil Topic::Animation.ask(topics(:papers), users(:mariano), instructions: "Otro"), "one is being made"
    assert_equal 1, Topic::Animation.where(topic: topics(:papers)).count

    first.update!(status: :ready)
    8.times { animation(topic: topics(:people), status: :accepted) }
    assert Topic::Animation.ask(topics(:people), users(:mariano), instructions: ""), "the tenth"
    assert_nil Topic::Animation.ask(topics(:shed), users(:mariano), instructions: ""), "the eleventh"
  end

  test "asking again after one got stuck works: the stuck one failed and doesn't count" do
    stuck = animation(created_at: (Topic::Animation::LIMIT + 1.minute).ago)

    again = Topic::Animation.ask(topics(:papers), users(:mariano), instructions: "")

    assert again.working?
    assert stuck.reload.discarded?, "the failed one is put aside by the new one"
    assert_equal 9, Topic::Animation.remaining_for(users(:mariano))
  end

  test "a queue that doesn't take the video leaves it failed, not waiting for no one" do
    job = Topic::AnimationJob.method(:perform_later)
    Topic::AnimationJob.define_singleton_method(:perform_later) { |*| raise "the queue is down" }

    video = Topic::Animation.ask(topics(:papers), users(:mariano), instructions: "")

    assert video.reload.failed?
    assert_equal "error", video.failure
  ensure
    Topic::AnimationJob.define_singleton_method(:perform_later, job)
  end

  test "a change leaves the video it changes to be seen until it's ready, and if it fails" do
    first = animation
    make(first, written)

    change = Topic::Animation.ask(topics(:papers), users(:mariano), instructions: "Más corto", based_on: first.reload)
    assert first.reload.ready?, "still there while the change is made"
    assert_equal change, Topic::Animation.current(topics(:papers), users(:mariano))

    make(change, *Array.new(Topic::Animation::TRIES) { written({ "scenes" => [] }) })
    assert change.reload.failed?
    assert_equal first, change.watchable, "the change failed: the video it changed is the one to see"

    second = Topic::Animation.ask(topics(:papers), users(:mariano), instructions: "Más corto", based_on: first)
    assert change.reload.discarded?
    make(second, written)
    assert second.reload.ready?
    assert first.reload.discarded?, "put aside once there's another to see"
    assert_equal second, second.watchable
  end

  test "putting a video aside or on the card forgets the changes of it that failed" do
    first = animation
    make(first, written)
    failed = animation(based_on: first, status: :failed, failure: "late")

    first.reload.put_aside

    assert first.reload.discarded?
    assert failed.reload.discarded?
    assert_nil Topic::Animation.current(topics(:papers), users(:mariano))

    second = animation
    make(second, written)
    other = animation(based_on: second, status: :failed, failure: "script")
    second.reload.accept
    assert other.reload.discarded?
  end

  test "a video goes on the card once, and one being made isn't put aside" do
    video = animation
    make(video, written)
    make(video.reload, written) { |fake| assert_empty fake.requests, "ready: it isn't made again" }

    assert_difference -> { topics(:papers).blocks.where(type: "Block::Animation").count }, 1 do
      video.accept
      Topic::Animation.find(video.id).accept
      video.accept
    end

    going = animation
    going.put_aside
    assert going.reload.working?
    going.accept
    assert going.reload.working?
  end

  test "the notice tells the user about each card's video while it's made and, once it ended, until they close it" do
    going = animation
    ready = animation(topic: topics(:people), status: :ready)
    animation(topic: topics(:about), status: :accepted)
    animation(user: users(:ana))

    assert_equal [ going, ready ], Topic::Animation.notices_for(users(:mariano))

    going.seen
    ready.seen
    assert_nil going.reload.seen_at, "one being made keeps its notice"
    assert_equal [ going ], Topic::Animation.notices_for(users(:mariano))

    going.update!(status: :failed, failure: "voice")
    assert_equal [ going ], Topic::Animation.notices_for(users(:mariano)), "how it ended is news"
    going.seen
    assert_empty Topic::Animation.notices_for(users(:mariano))
  end

  test "the notice is about the video the user is on for a card: the change, not the video it changes" do
    shown = animation(status: :ready)
    change = animation(based_on: shown)
    assert_equal [ change ], Topic::Animation.notices_for(users(:mariano))

    change.update!(status: :failed, failure: "script")
    assert_equal [ change ], Topic::Animation.notices_for(users(:mariano))

    change.seen
    assert_empty Topic::Animation.notices_for(users(:mariano)), "the one it changed was there before: no news"
  end

  test "the notice gives up on a video past its time, and says nothing of a card that's gone or isn't the user's to see" do
    stuck = animation(created_at: (Topic::Animation::LIMIT + 1.minute).ago)

    assert_equal [ stuck ], Topic::Animation.notices_for(users(:mariano))
    assert_equal [ "failed", "late" ], [ stuck.reload.status, stuck.failure ]

    topics(:papers).update!(deleted_at: Time.current)
    assert_empty Topic::Animation.notices_for(users(:mariano))
  end

  test "what the notices say changes when a video ends, so the page that asks finds out" do
    video = animation
    before = Topic::Animation.state_of(Topic::Animation.notices_for(users(:mariano)))

    assert_equal before, Topic::Animation.state_of(Topic::Animation.notices_for(users(:mariano)))
    video.update!(status: :ready)
    assert_not_equal before, Topic::Animation.state_of(Topic::Animation.notices_for(users(:mariano)))
  end

  test "a video made tells the notice on whatever page the user is, as news" do
    video = animation

    streams = capture_turbo_stream_broadcasts([ users(:mariano), :animation_notices ]) { make(video, written) }

    assert_equal [ [ "replace", "animation-notices" ] ], streams.map { |stream| [ stream["action"], stream["target"] ] }
    notice = streams.first.to_html
    assert_includes notice, "video-notice is-ready is-fresh"
    assert_includes notice, "Tu video está listo"
    assert_includes notice, topic_path(topics(:papers), anchor: "animation-modal")
  end

  test "a video that failed tells the notice too, with a way to ask again" do
    video = animation(instructions: "Corto")

    fake = FakeClaude.new([ written ])
    video.define_singleton_method(:client) { fake }

    streams = capture_turbo_stream_broadcasts([ users(:mariano), :animation_notices ]) do
      with_piper_saying(error: Topic::Animation::Voice::Error.new("Piper failed")) { video.make }
    end

    notice = streams.first.to_html
    assert_includes notice, "video-notice is-failed is-fresh"
    assert_includes notice, "No se pudo grabar la voz"
    assert_includes notice, "Probar de nuevo"
  end

  test "on a development machine the month's videos are counted but never run out" do
    Topic::Animation::PER_MONTH.times { animation(status: :accepted) }
    assert_nil Topic::Animation.ask(topics(:papers), users(:mariano), instructions: "")
    assert_not Topic::Animation.left_for?(users(:mariano))

    Rails.configuration.x.unlimited_videos = true
    assert Topic::Animation.left_for?(users(:mariano))
    assert_enqueued_with(job: Topic::AnimationJob) do
      assert Topic::Animation.ask(topics(:papers), users(:mariano), instructions: "").working?
    end
    assert_equal 0, Topic::Animation.remaining_for(users(:mariano))
    assert_nil Topic::Animation.ask(topics(:papers), users(:mariano), instructions: ""), "still one at a time"
  ensure
    Rails.configuration.x.unlimited_videos = nil
  end
end
