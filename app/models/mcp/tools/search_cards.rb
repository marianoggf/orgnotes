# Finds cards by their words, in one company or in all of them: the cards with the most of the words looked for first,
# a word in the title counting twice. Accents and case don't matter. Plain words rather than Claude: the one asking is
# already Claude, and it can read the cards it finds.
class MCP::Tools::SearchCards < MCP::Tool
  LIMIT = 15

  def definition
    {
      name: name, title: I18n.t("mcp.tools.#{name}"),
      description: "Find cards by words in their title or blocks, in one company or in all of them. Accents and case don't matter, " \
        "and words of one or two letters are left out. Returns the best matches, each with its card_id, company, title, kind, " \
        "a line of it and its link; read_card has the rest. Look for a few telling words (a name, a place, a subject), and try " \
        "others when nothing comes up. When the user wants to note something down, ask where it goes as the instructions say.",
      inputSchema: {
        type: "object", additionalProperties: false, required: %w[ query ],
        properties: {
          query: { type: "string", description: "The words to look for." },
          organization_id: { type: "string", description: "Only in this company. Leave it out to search them all." }
        }
      },
      annotations: { readOnlyHint: true, openWorldHint: false }
    }
  end

  def call(arguments)
    words = plain(arguments["query"]).scan(/[[:alnum:]]+/).select { |word| word.size > 2 }.uniq
    raise MCP::Tools::Error, "Give a few words to look for, of three letters or more." if words.empty?

    scope = cards.includes(:organization, :kind, blocks: { files_attachments: :blob })
    scope = scope.where(organization: organization(arguments["organization_id"])) if arguments["organization_id"].present?
    found = scope.filter_map do |topic|
      text, title = plain(topic.plain_text), plain(topic.title)
      score = words.count { |word| text.include?(word) } + words.count { |word| title.include?(word) }
      [ topic, score ] if score.positive?
    end
    return "No card has any of those words." if found.empty?

    { cards: found.sort_by { |topic, score| [ -score, topic.organization.name, topic.position.to_i ] }.first(LIMIT).map { |topic, _score| summary(topic) } }.to_json
  end

  private
    def plain(text)
      I18n.transliterate(text.to_s).downcase
    end

    def summary(topic)
      { card_id: topic.id, organization_id: topic.organization.slug, title: topic.title, kind: topic.kind.name,
        published: topic.published?, peek: topic.peek.truncate(160), url: card_url(topic) }
    end
end
