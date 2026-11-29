require "test_helper"

class Organization::SearchTest < ActiveSupport::TestCase
  setup { @aldea = organizations(:aldea) }

  def picks(*cards)
    claude_message(:end_turn, { type: "text", text: { cards: cards }.to_json })
  end

  test "the cards Claude picks come back in its order, each with its reason" do
    search = Organization::Search.new(@aldea, "  ¿quién lleva   los números? ", user: users(:mariano))
    fake = claude_answers(search, picks(
      { topic_id: topics(:people).id, reason: "El contador está acá" },
      { topic_id: topics(:about).id, reason: " Lo que hacen " }))

    with_ai_model("opus") do
      assert_equal [ [ topics(:people), "El contador está acá" ], [ topics(:about), "Lo que hacen" ] ],
        search.results.map { |result| [ result.topic, result.reason ] }
    end
    assert_nil search.error

    request = fake.requests.sole
    assert_equal "claude-opus-5-5", request[:model]
    assert_equal [ { role: "user", content: "¿quién lleva los números?" } ], request[:messages]
    assert_equal :json_schema, request.dig(:output_config, :format_, :type)
    assert_equal :default, request[:fallbacks]
    prompt = request[:system_].sole
    assert_equal({ type: "ephemeral" }, prompt[:cache_control])
    assert_match %("topic_id":#{topics(:papers).id}), prompt[:text]
  end

  test "on Haiku it searches without the fallback" do
    search = Organization::Search.new(@aldea, "luz", user: users(:mariano))
    fake = claude_answers(search, picks)
    with_ai_model("haiku") { search.results }

    request = fake.requests.sole
    assert_equal "claude-haiku-5-5", request[:model]
    assert_nil request[:fallbacks]
    assert_nil request[:betas]
  end

  test "only the organization's saved cards, once each" do
    search = Organization::Search.new(@aldea, "galpón", user: users(:mariano))
    claude_answers(search, picks(
      { topic_id: topics(:shed).id, reason: "De otra organización" },
      { topic_id: topics(:new_draft).id, reason: "Un borrador" },
      { topic_id: topics(:papers).id, reason: "Los papeles" },
      { topic_id: topics(:papers).id, reason: "Otra vez" },
      { topic_id: 0, reason: "Inventada" }))

    assert_equal [ topics(:papers) ], search.results.map(&:topic)
  end

  test "it reads and picks the user's own unpublished cards, never someone else's" do
    search = Organization::Search.new(organizations(:bosque), "ideas", user: users(:mariano))
    fake = claude_answers(search, picks(
      { topic_id: topics(:others_idea).id, reason: "La de Ana" },
      { topic_id: topics(:idea).id, reason: "La tuya" }))

    assert_equal [ topics(:idea) ], search.results.map(&:topic)
    prompt = fake.requests.sole[:system_].sole[:text]
    assert_match "Poner paneles solares", prompt
    assert_no_match "Subir el alquiler", prompt
  end

  test "nothing matches" do
    search = Organization::Search.new(@aldea, "hipopótamo", user: users(:mariano))
    claude_answers(search, picks)

    assert_empty search.results
    assert_nil search.error
  end

  test "an empty search doesn't call Claude" do
    search = Organization::Search.new(@aldea, "   ", user: users(:mariano))
    fake = claude_answers(search)

    assert_empty search.results
    assert_empty fake.requests
  end

  test "a failed search says why" do
    search = Organization::Search.new(@aldea, "luz", user: users(:mariano))
    claude_answers(search, Anthropic::Errors::APIConnectionError.new(url: URI("https://api.anthropic.com"), request: nil))
    assert_empty search.results
    assert_equal :unreachable, search.error

    search = Organization::Search.new(@aldea, "luz", user: users(:mariano))
    claude_answers(search, claude_message(:refusal))
    assert_empty search.results
    assert_equal :refused, search.error

    search = Organization::Search.new(@aldea, "luz", user: users(:mariano))
    claude_answers(search, claude_message(:end_turn, { type: "text", text: "no es JSON" }))
    assert_empty search.results
    assert_equal :failed, search.error
  end
end
