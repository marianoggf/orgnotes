# The cards a share could go to (decision 134): Claude reads every saved card of every organization, as the search
# does for one (Organization::Search), and what was shared (its text, what its audios and videos say, its pictures
# and PDFs as they are, what its Word and text files say), and picks the three most alike, each with a line saying
# why. Asked again, it leaves out the ones it already picked. One call per round.
class Share::Recommendation
  SCHEMA = Organization::Search::SCHEMA

  attr_reader :share, :error

  def initialize(share)
    @share = share
  end

  # The cards it picked, most alike first, as { "topic_id", "reason" }: Share::ROUND at most, none when no card left
  # is about it, and none when it failed (`error` says why).
  def results
    @results ||= found
  end

  private
    def found
      response = client.beta.messages.create(**request)
      return failed(:refused) if response.stop_reason == :refusal

      text = response.content.filter_map { |block| block.text if block.type == :text }.join
      seen = share.recommended.flatten(1).map { |pick| pick["topic_id"] }
      picks = JSON.parse(text).fetch("cards").uniq { |pick| pick["topic_id"] }.reject { |pick| seen.include?(pick["topic_id"]) }
      known = Topic.saved.visible_to(share.user).where(id: picks.map { |pick| pick["topic_id"] }).ids
      picks.select { |pick| known.include?(pick["topic_id"]) }.first(Share::ROUND).map { |pick| { "topic_id" => pick["topic_id"], "reason" => pick["reason"].to_s.strip } }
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
      @error = reason.to_s
      []
    end

    def client
      Anthropic::Client.new(api_key: Rails.application.credentials.dig(:anthropic, :api_key))
    end

    def request
      {
        model: AiModel.id, max_tokens: 4_000,
        output_config: { effort: :low, format_: { type: :json_schema, schema: SCHEMA } },
        system_: [ { type: "text", text: prompt, cache_control: { type: "ephemeral" } } ],
        messages: [ { role: "user", content: shared } ]
      }.merge(AiModel.fallbacks)
    end

    # What was shared, for Claude: the files it can read, what the audios and videos say, the names of the files it
    # has nothing else of, the text, and the cards it already recommended.
    def shared
      files = Share::Files.new(share).content
      read = files.filter_map { |block| block[:text][/\AShared file "(.*)":\z/, 1] if block[:type] == "text" }
      said = share.heard.map do |blob|
        transcript = Transcript.read(blob)
        { type: "text", text: transcript ? "Shared #{blob.audio? ? "audio" : "video"} \"#{blob.filename}\", transcribed:\n#{transcript}" : "Shared #{blob.audio? ? "audio" : "video"} \"#{blob.filename}\": nothing could be made out in it." }
      end
      unread = share.blobs.reject { |blob| Transcript.heard?(blob) || read.include?(blob.filename.to_s) }
        .map { |blob| { type: "text", text: "Shared file \"#{blob.filename}\": it can't be read, so there's only its name." } }
      text = { type: "text", text: "Shared text:\n#{share.text}" } if share.text.present?
      seen = share.recommended.flatten(1).map { |pick| pick["topic_id"] }
      asked = "Which cards could this go on?#{" You already recommended the cards with topic_id #{seen.join(", ")}: pick others." if seen.any?}"
      [ *files, *said, *unread, text, { type: "text", text: asked } ].compact
    end

    def prompt
      organizations = Organization.alphabetically.map { |organization| organization.to_assistant(user: share.user) }
      <<~PROMPT.strip
        You recommend cards in Empresas, a small private app where each organization (a family company) has topics, shown as cards, and a card is a title plus blocks. The user shared something to the app from their phone, usually from WhatsApp: a voice note (you get what it says, transcribed, so expect slips in names and numbers), a message, a photo, a PDF. They want to add it to a card that already exists, and you say which.

        Pick the #{Share::ROUND} cards it most likely belongs on, the most likely first, from any of the organizations. Go by what it's about, not by its exact words: a roofer's quote belongs on the card about the roof before the one that lists suppliers. Pick fewer than #{Share::ROUND} when fewer are about it, and none when no card is: never pick a card only to fill the list. When you only have a file's name, go by the name.

        For each card, a reason in Spanish, a dozen words at most, saying what in the card makes it the place ("Ya habla de las goteras del galpón", "Tiene los presupuestos de arreglos"). Plain text, no quotes around it.

        Today is #{Date.current.iso8601}. The organizations, each with its profile and its cards as topics with their topic_id:
        <organizations>
        #{organizations.to_json}
        </organizations>
      PROMPT
    end
end
