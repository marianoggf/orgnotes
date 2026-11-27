require "test_helper"

class SearchesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano) }

  test "the cards Claude picks take the list's place, with their reasons" do
    answer = claude_message(:end_turn, { type: "text", text: { cards: [ { topic_id: topics(:people).id, reason: "El contador está acá" } ] }.to_json })

    with_claude_answering(answer) do
      post organization_searches_url(organizations(:aldea)), params: { query: "¿quién lleva los números?" }, as: :turbo_stream
    end

    assert_response :success
    assert_select "turbo-stream[action=update][target=search_results] [data-search-target=results]"
    assert_equal [ "Con quién hablar" ], css_select(".entry-link").map(&:text)
    assert_select ".entry-peek", "El contador está acá"
    assert_select ".entry-grip", count: 0
  end

  test "when nothing matches, it says so" do
    with_claude_answering(claude_message(:end_turn, { type: "text", text: { cards: [] }.to_json })) do
      post organization_searches_url(organizations(:aldea)), params: { query: "hipopótamo" }, as: :turbo_stream
    end

    assert_select ".entries-none", "En Aldea S.A., ninguna tarjeta coincide con “hipopótamo”."
  end

  test "with the AI off, it says so" do
    with_ai_calls_file do
      AiCalls.on = false

      with_claude_answering do |fake|
        post organization_searches_url(organizations(:aldea)), params: { query: "luz" }, as: :turbo_stream
        assert_empty fake.requests
      end
    end

    assert_select ".entries-none", I18n.t("assistant.ai_off")
  end

  test "when Claude can't be reached, it says so" do
    with_claude_answering(Anthropic::Errors::APIConnectionError.new(url: URI("https://api.anthropic.com"), request: nil)) do
      post organization_searches_url(organizations(:aldea)), params: { query: "luz" }, as: :turbo_stream
    end

    assert_select ".entries-none", I18n.t("assistant.unreachable")
  end
end
