require "test_helper"

class Feedback::IssueTest < ActiveSupport::TestCase
  setup do
    @feedback = users(:mariano).feedbacks.create!(comment: "Estaría bueno ordenar las tarjetas por fecha", page: "/organizations/1", revision: "abc123")
    @issue = Feedback::Issue.new(@feedback)
  end

  test "Claude reads what they wrote and the page they were on, and gives it a type and a title" do
    with_claude_answering(drafted) do |fake|
      assert_equal({ "type" => "Feature", "title" => "Ordenar las tarjetas por fecha" }, @issue.draft)
      assert_equal "What they wrote: Estaría bueno ordenar las tarjetas por fecha\n\nThe page they were on: /organizations/1",
        fake.requests.first[:messages].first[:content]
    end
  end

  test "it files the comment as written, with the page, in the user's name and with no area label" do
    sent = nil
    linear = fake_linear { |input| sent = input; "https://linear.app/marianoggf/issue/MAR-41" }

    assert_equal "https://linear.app/marianoggf/issue/MAR-41", with_claude_answering(drafted) { @issue.create(linear) }
    assert_equal [ "Ordenar las tarjetas por fecha", users(:mariano), "Feature", nil ], sent.values_at(:title, :user, :type, :area_label_id)
    assert_match "> Estaría bueno ordenar las tarjetas por fecha", sent[:description]
    assert_match "`/organizations/1`", sent[:description]
    assert_match "Pedido #{@feedback.id} · versión abc123", sent[:description]
  end

  test "without Linear's credentials Claude isn't asked, and when Claude drafts nothing it's a Bug titled with the comment" do
    assert_nil @issue.create(fake_linear(configured: false) { flunk "Linear was called" })

    with_claude_answering(claude_message(:end_turn, { type: "text", text: "No sé." })) do
      assert_equal({ "type" => "Bug", "title" => "Estaría bueno ordenar las tarjetas por fecha" }, @issue.draft)
    end
  end

  test "Claude is asked once and briefly, and when it doesn't answer in time it's a Bug titled with the comment" do
    options = nil
    Anthropic::Client.define_singleton_method(:new) do |**given|
      options = given
      Object.new.tap { |client| client.define_singleton_method(:messages) { raise Anthropic::Errors::APITimeoutError.new(url: nil, request: nil) } }
    end

    assert_equal({ "type" => "Bug", "title" => "Estaría bueno ordenar las tarjetas por fecha" }, @issue.draft)
    assert_equal [ 10, 0 ], options.values_at(:timeout, :max_retries)
  ensure
    Anthropic::Client.singleton_class.remove_method(:new)
  end

  # --- Sent from a card's video modal (decision 95) ---

  SCRIPT = { "scenes" => [ { "technique" => "phrase", "says" => "Hola.", "text" => "Hola", "start" => 0.0, "length" => 2.0 } ], "length" => 2.0 }.freeze

  def about_video(comment = "La voz dice mal el apellido")
    feedback = users(:mariano).feedbacks.create!(comment: comment, topic: topics(:papers), page: "https://empresas.example/topics/#{topics(:papers).id}", revision: "abc123")
    Feedback::Issue.new(feedback)
  end

  def video(**attributes)
    Topic::Animation.create!(topic: topics(:papers), user: users(:mariano), status: :ready, script: SCRIPT, **attributes).tap do |video|
      video.audio.attach(io: StringIO.new("RIFF voice"), filename: "video.wav", content_type: "audio/wav")
    end
  end

  test "one about a card's video tells Claude so, and takes the card's address and a copy of the video they had in front: its script and its voice" do
    shown = video(instructions: "Contalo corto")
    sent, kept = nil, []
    linear = fake_linear(kept: kept) { |input| sent = input; "https://linear.app/marianoggf/issue/MAR-51" }

    with_claude_answering(drafted) do |fake|
      about_video.create(linear)
      assert_includes fake.requests.first[:messages].first[:content], "They sent it from the modal of a card's narrated video"
    end

    assert_includes sent[:description], "**Desde:** https://empresas.example/topics/#{topics(:papers).id}\n"
    assert_includes sent[:description], "**El video:** uno que pidió y todavía no puso en la tarjeta (Topic::Animation #{shown.id})"
    assert_includes sent[:description], "**Lo que le pidió al video**\n\n> Contalo corto"
    assert_equal [ [ "RIFF voice", "video-tarjeta-#{topics(:papers).id}.wav", "audio/wav" ] ], kept
    assert_includes sent[:description], "**La voz:** [video-tarjeta-#{topics(:papers).id}.wav](https://uploads.linear.app/voice)"
    assert_includes sent[:description], "+++ El guion del video\n\n```json\n#{JSON.pretty_generate(shown.reload.script)}\n```\n\n+++"
  end

  test "with no video asked for it takes the card's own, and with none at all it says so" do
    sent = nil
    linear = fake_linear { |input| sent = input; "url" }

    with_claude_answering(drafted) { about_video.create(linear) }
    assert_includes sent[:description], "**El video:** ninguno a la vista"
    assert_not_includes sent[:description], "El guion"

    video.accept
    topics(:papers).blocks.reset
    with_claude_answering(drafted) { about_video.create(linear) }
    assert_includes sent[:description], "**El video:** el que la tarjeta ya tiene"
    assert_includes sent[:description], %("text": "Hola")
    assert_not_includes sent[:description], %("audio")
    assert_includes sent[:description], "**La voz:** [video-tarjeta-"
  end

  test "it says how the last one asked for failed, and goes without the voice when Linear can't keep it" do
    video.accept
    topics(:papers).blocks.reset
    Topic::Animation.create!(topic: topics(:papers), user: users(:mariano), status: :failed, failure: "voice", instructions: "Ponelo al día")
    sent = nil
    linear = fake_linear { |input| sent = input; "url" }
    linear.define_singleton_method(:upload) { |*, **| raise "Linear's storage answered 500" }

    with_claude_answering(drafted) { assert_equal "url", about_video.create(linear) }

    assert_includes sent[:description], "**El último que pidió falló:** voice"
    assert_includes sent[:description], "> Ponelo al día"
    assert_includes sent[:description], "**La voz:** no se pudo subir"
    assert_includes sent[:description], "+++ El guion del video"
  end

  private
    def fake_linear(configured: true, kept: [], &filed)
      Linear.new.tap do |linear|
        linear.define_singleton_method(:configured?) { configured }
        linear.define_singleton_method(:file) { |**input| filed.call(input) }
        linear.define_singleton_method(:upload) { |data, filename:, content_type:| kept << [ data, filename, content_type ]; "https://uploads.linear.app/voice" }
      end
    end

    def drafted
      claude_message(:tool_use, { type: "tool_use", id: "d1", name: "file_issue", input: { type: "Feature", title: "Ordenar las tarjetas por fecha" } })
    end
end
