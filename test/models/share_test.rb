require "test_helper"

class ShareTest < ActiveSupport::TestCase
  include ActionDispatch::TestProcess::FixtureFile
  include ActiveJob::TestHelper

  setup { @mariano = users(:mariano) }

  def picks(*cards)
    claude_message(:end_turn, { type: "text", text: { cards: cards }.to_json })
  end

  test "what Android sends is kept as the user's: the files, and the title, text and link as one text" do
    share = Share.receive(@mariano, title: " Presupuesto ", text: "Mirá esto", url: "", files: [ fixture_file_upload("nota_de_voz.opus"), "" ])

    assert_equal @mariano, share.user
    assert_equal "Presupuesto\nMirá esto", share.text
    assert_equal [ "nota_de_voz.opus" ], share.blobs.map { |blob| blob.filename.to_s }
    assert share.blobs.sole.audio?, "the kind comes from the file, whatever the phone called it"
    assert_equal :audio, share.kind
  end

  test "a text that says the same twice is kept once, and nothing shared is no share" do
    assert_equal "https://ejemplo.com", Share.receive(@mariano, text: "https://ejemplo.com", url: "https://ejemplo.com").text
    assert_nil Share.receive(@mariano, title: " ", text: nil, files: [])
  end

  test "it takes no more than its share of text and files" do
    files = Array.new(Share::FILES + 2) { fixture_file_upload("photo.jpg", "image/jpeg") }
    share = Share.receive(@mariano, text: "a" * (Share::LONGEST + 50), files: files)

    assert_equal Share::LONGEST, share.text.size
    assert_equal Share::FILES, share.files.count
    assert_equal :files, share.kind
  end

  test "the shares from before the day they're kept go when a new one comes" do
    old = Share.create!(user: users(:ana), text: "viejo", created_at: 2.days.ago)
    recent = Share.create!(user: @mariano, text: "de hoy", created_at: 2.hours.ago)

    Share.receive(@mariano, text: "nuevo")

    assert_not Share.exists?(old.id)
    assert Share.exists?(recent.id)
  end

  test "what it is, by what came" do
    assert_equal :text, Share.create!(user: @mariano, text: "hola").kind
    assert_equal :picture, Share.create!(user: @mariano, files: [ stored("photo.jpg") ]).kind
    assert_equal :file, Share.create!(user: @mariano, files: [ stored("acta.pdf") ]).kind
  end

  test "what waits in the card's field says what to do with it, and brings the text whole" do
    audio = Share.create!(user: @mariano, files: [ stored("nota_de_voz.opus") ])
    assert_equal "Sumá este audio y lo que dice.", audio.instruction
    assert_equal "Armá una tarjeta con este audio y lo que dice.", audio.instruction(new_card: true)

    text = Share.create!(user: @mariano, text: "El techista cobra $850.000. " * 80)
    assert_equal "Sumá esto que me mandaron. «#{text.text}»", text.instruction
  end

  test "asking for cards says it's looking and queues the round" do
    share = Share.create!(user: @mariano, text: "El techo del galpón", error: "failed")

    assert_enqueued_with(job: Share::RecommendJob, args: [ share ]) { share.recommend_later }

    assert share.recommending?
    assert_nil share.error
  end

  test "a round that never came back stops counting" do
    share = Share.create!(user: @mariano, text: "hola", recommending_at: (Share::STUCK + 1.minute).ago)

    assert_not share.recommending?
  end

  test "a round transcribes the audio, asks Claude and keeps its cards, and the page is told" do
    share = Share.create!(user: @mariano, files: [ stored("nota_de_voz.opus") ], recommending_at: Time.current)
    answer = picks({ topic_id: topics(:shed).id, reason: "Habla del techo" }, { topic_id: topics(:papers).id, reason: "Tiene los presupuestos" })

    assert_broadcasts(share.to_gid_param, 1) do
      with_transcribing("Hay que cambiar seis chapas del galpón.") do |heard|
        with_claude_answering(answer) { share.recommend }
        assert_equal [ "nota_de_voz.opus" ], heard
      end
    end

    share.reload
    assert_not share.recommending?
    assert_nil share.error
    assert_equal [ [ topics(:shed), "Habla del techo" ], [ topics(:papers), "Tiene los presupuestos" ] ], share.latest.map { |card| [ card.topic, card.reason ] }
    assert_equal "Hay que cambiar seis chapas del galpón.", Transcript.read(share.blobs.sole)
  end

  test "each round comes after the ones before, and one with no cards says there are no more" do
    share = Share.create!(user: @mariano, text: "El techo", recommended: [ [ { "topic_id" => topics(:shed).id, "reason" => "Habla del techo" } ] ])

    with_claude_answering(picks({ topic_id: topics(:papers).id, reason: "Papeles" })) { share.recommend }
    assert_equal [ topics(:papers) ], share.latest.map(&:topic)
    assert_equal [ topics(:shed), topics(:papers) ], share.recommendations.map(&:topic)
    assert_not share.exhausted?

    with_claude_answering(picks) { share.recommend }
    assert share.exhausted?
    assert_empty share.latest
    assert_equal 2, share.recommendations.size
  end

  test "a card the user stopped seeing is left out of what was recommended" do
    share = Share.create!(user: @mariano, text: "x", recommended: [ [ { "topic_id" => topics(:others_idea).id, "reason" => "a" }, { "topic_id" => topics(:idea).id, "reason" => "b" } ] ])

    assert_equal [ topics(:idea) ], share.latest.map(&:topic)
  end

  test "when Claude fails the rounds stay as they were and it says why" do
    share = Share.create!(user: @mariano, text: "El techo", recommended: [ [ { "topic_id" => topics(:shed).id, "reason" => "a" } ] ], recommending_at: Time.current)

    with_claude_answering(Anthropic::Errors::APIConnectionError.new(url: URI("https://api.anthropic.com"), request: nil)) { share.recommend }

    assert_equal "unreachable", share.reload.error
    assert_equal 1, share.recommended.size
    assert_not share.recommending?
  end

  test "an audio that couldn't be transcribed, with nothing else to go by, asks nothing of Claude and says so" do
    share = Share.create!(user: @mariano, files: [ stored("nota_de_voz.opus") ], recommending_at: Time.current)

    with_transcribing(Transcript::Error.new("ElevenLabs answered 401")) { share.recommend }

    assert_equal "untranscribed", share.reload.error
    assert_not share.recommended?
    assert_not share.recommending?
  end

  test "with a text beside the audio that failed, it still recommends by the text" do
    share = Share.create!(user: @mariano, text: "El techo del galpón", files: [ stored("nota_de_voz.opus") ])

    with_transcribing(Transcript::Error.new("no")) do
      with_claude_answering(picks({ topic_id: topics(:shed).id, reason: "Habla del techo" })) { share.recommend }
    end

    assert_nil share.error
    assert_equal [ topics(:shed) ], share.latest.map(&:topic)
  end

  test "a round that breaks some other way still stops the page from waiting" do
    share = Share.create!(user: @mariano, text: "El techo", recommending_at: Time.current)

    assert_raises(RuntimeError) do
      with_claude_answering(RuntimeError.new("roto")) { share.recommend }
    end

    assert_equal "failed", share.reload.error
    assert_not share.recommending?
  end
end
