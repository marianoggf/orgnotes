require "test_helper"

class Organization::SearchTest < ActiveSupport::TestCase
  setup do
    @aldea = organizations(:aldea)
    Current.session = users(:mariano).sessions.create!
  end

  def picks(*cards)
    claude_message(:end_turn, { type: "text", text: { cards: cards }.to_json })
  end

  test "the cards Claude picks come back in its order, each with its reason" do
    search = Organization::Search.new(@aldea, "  ¿quién lleva   los números? ")
    fake = claude_answers(search, picks(
      { topic_id: topics(:people).id, reason: "El contador está acá" },
      { topic_id: topics(:about).id, reason: " Lo que hacen " }))

    assert_equal [ [ topics(:people), "El contador está acá" ], [ topics(:about), "Lo que hacen" ] ],
      search.results.map { |result| [ result.topic, result.reason ] }
    assert_nil search.error

    request = fake.requests.sole
    assert_equal Assistant::Conversation::MODEL, request[:model]
    assert_equal [ { role: "user", content: "¿quién lleva los números?" } ], request[:messages]
    assert_equal :json_schema, request.dig(:output_config, :format_, :type)
    assert_equal :default, request[:fallbacks]
    prompt = request[:system_].sole
    assert_equal({ type: "ephemeral" }, prompt[:cache_control])
    assert_match %("topic_id":#{topics(:papers).id}), prompt[:text]
  end

  test "where the environment names a cheaper model, it searches with that one, without the fallback" do
    Rails.configuration.x.search_model = "claude-haiku-5-5"
    search = Organization::Search.new(@aldea, "luz")
    fake = claude_answers(search, picks)
    search.results

    request = fake.requests.sole
    assert_equal "claude-haiku-5-5", request[:model]
    assert_nil request[:fallbacks]
    assert_nil request[:betas]
  ensure
    Rails.configuration.x.search_model = nil
  end

  test "only the organization's saved cards, once each" do
    search = Organization::Search.new(@aldea, "galpón")
    claude_answers(search, picks(
      { topic_id: topics(:shed).id, reason: "De otra organización" },
      { topic_id: topics(:new_draft).id, reason: "Un borrador" },
      { topic_id: topics(:papers).id, reason: "Los papeles" },
      { topic_id: topics(:papers).id, reason: "Otra vez" },
      { topic_id: 0, reason: "Inventada" }))

    assert_equal [ topics(:papers) ], search.results.map(&:topic)
  end

  test "nothing matches" do
    search = Organization::Search.new(@aldea, "hipopótamo")
    claude_answers(search, picks)

    assert_empty search.results
    assert_nil search.error
  end

  test "an empty search doesn't call Claude" do
    search = Organization::Search.new(@aldea, "   ")
    fake = claude_answers(search)

    assert_empty search.results
    assert_empty fake.requests
  end

  test "with the AI off it doesn't call Claude, and says so" do
    Current.user.update!(ai_enabled: false)
    search = Organization::Search.new(@aldea, "luz")
    fake = claude_answers(search)

    assert_empty search.results
    assert_equal :ai_off, search.error
    assert_empty fake.requests
  end

  test "a failed search says why" do
    search = Organization::Search.new(@aldea, "luz")
    claude_answers(search, Anthropic::Errors::APIConnectionError.new(url: URI("https://api.anthropic.com"), request: nil))
    assert_empty search.results
    assert_equal :unreachable, search.error

    search = Organization::Search.new(@aldea, "luz")
    claude_answers(search, claude_message(:refusal))
    assert_empty search.results
    assert_equal :refused, search.error

    search = Organization::Search.new(@aldea, "luz")
    claude_answers(search, claude_message(:end_turn, { type: "text", text: "no es JSON" }))
    assert_empty search.results
    assert_equal :failed, search.error
  end
end
