# Finds an organization's cards from what the user writes, by what it means rather than by its exact words: Claude
# reads every saved card (the way the assistant knows them) and picks the ones that have what they're looking for,
# most likely first, each with a line saying why. One call per search, made when the user sends it.
class Organization::Search
  LONGEST = 500

  Result = Data.define(:topic, :reason)

  SCHEMA = {
    type: "object", additionalProperties: false, required: %w[ cards ],
    properties: {
      cards: {
        type: "array",
        items: {
          type: "object", additionalProperties: false, required: %w[ topic_id reason ],
          properties: { topic_id: { type: "integer" }, reason: { type: "string" } }
        }
      }
    }
  }.freeze

  attr_reader :organization, :query, :error

  def initialize(organization, query)
    @organization = organization
    @query = query.to_s.squish.first(LONGEST)
  end

  # The cards it picked, in its order. Empty when nothing matches, and when the search failed (`error` says why).
  def results
    @results ||= query.empty? ? [] : found
  end

  private
    def found
      return failed(:ai_off) unless Current.user.ai_enabled?

      response = client.beta.messages.create(**request)
      return failed(:refused) if response.stop_reason == :refusal

      text = response.content.filter_map { |block| block.text if block.type == :text }.join
      picks = JSON.parse(text).fetch("cards").uniq { |pick| pick["topic_id"] }
      topics = organization.topics.saved.where(id: picks.map { |pick| pick["topic_id"] }).index_by(&:id)
      picks.filter_map { |pick| Result.new(topics[pick["topic_id"]], pick["reason"].to_s.strip) if topics[pick["topic_id"]] }
    rescue JSON::ParserError, KeyError
      failed(:failed)
    rescue Anthropic::Errors::AuthenticationError
      failed(:bad_key)
    rescue Anthropic::Errors::RateLimitError
      failed(:busy)
    rescue Anthropic::Errors::APIConnectionError
      failed(:unreachable)
    rescue Anthropic::Errors::APIError => error
      Rails.logger.error("Claude: #{error.message}")
      failed(:failed)
    end

    def failed(reason)
      @error = reason
      []
    end

    # The assistant's model, or a cheaper one where the environment says so (Haiku in development, decision 30).
    # An unset `config.x` key reads as an empty set of options, not nil, hence `presence`.
    def model
      Rails.configuration.x.search_model.presence || Assistant::Conversation::MODEL
    end

    def client
      Anthropic::Client.new(api_key: Rails.application.credentials.dig(:anthropic, :api_key))
    end

    def request
      {
        model: model, max_tokens: 4_000,
        output_config: { effort: :low, format_: { type: :json_schema, schema: SCHEMA } },
        system_: [ { type: "text", text: prompt, cache_control: { type: "ephemeral" } } ],
        messages: [ { role: "user", content: query } ]
      }.merge(fallbacks)
    end

    # On the assistant's model, a request Claude declines is tried again on the model Anthropic picks for it.
    # Haiku has no such fallback.
    def fallbacks
      model == Assistant::Conversation::MODEL ? { betas: [ "server-side-fallback-2026-07-01" ], fallbacks: :default } : {}
    end

    def prompt
      <<~PROMPT.strip
        You find cards in Empresas, a small private app where each organization (a family company) has topics, shown as cards, and a card is a title plus blocks. The user writes, or dictates, what they're looking for in #{organization.name}'s cards, in Spanish: a question, a few words, a name, sometimes with typos or transcription slips.

        Pick the cards that have what they're looking for. Go by what they mean, not by their exact words: "¿quién lleva los números?" is the card where the accountant is, "luz" the one with the electricity bill. Most likely first, and few: only the cards that really have it, none when no card does. Never pick a card for a fact it doesn't have.

        For each card, a reason in Spanish, a dozen words at most, saying what in it answers them ("Cristina Ferrari maneja la sociedad", "Vence el 15 ene 2027"). Plain text, no quotes around it.

        Today is #{Date.current.iso8601}. The cards, inside the organization's profile, as topics with their topic_id:
        <organization>
        #{organization.to_assistant.to_json}
        </organization>
      PROMPT
    end
end
