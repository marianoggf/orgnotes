require "test_helper"

class Topic::AnimationTest < ActiveSupport::TestCase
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
    with_piper_saying { |said| animation.make; yield fake, said if block_given? }
  end

  test "each user asks for five a month, and a video that failed doesn't count" do
    travel_to Time.zone.local(2026, 12, 10) do
      animation(created_at: 1.month.ago)
      3.times { animation }
      animation(status: :failed)
      animation(user: users(:ana))

      assert_equal 2, Topic::Animation.remaining_for(users(:mariano))
      assert_equal 4, Topic::Animation.remaining_for(users(:ana))
      2.times { animation }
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

  test "Claude writes the script from the card and the instructions, and Piper says it, one scene after the other" do
    video = animation(instructions: "  Contalo corto  ")

    make(video, written) do |fake, said|
      request = fake.requests.first
      assert_equal AiModel.id, request[:model]
      assert_equal :json_schema, request[:output_config][:format][:type]
      asked = request[:messages].first[:content]
      assert_includes asked, "Papeles"
      assert_includes asked, "1. photo.jpg"
      assert_includes asked, "The user's instructions:\nContalo corto"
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
      asked = fake.requests.first[:messages].first[:content]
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
end
