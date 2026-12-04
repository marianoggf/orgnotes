# The cards about what the user wants to note down, shown in the chat as the company's list in the app shows them
# (MCP::CardView), so the user picks before anything is written: add to one of them, open one and change it
# themselves, or make a new one. Claude picks the cards (after search_cards) and says why each one is related.
class MCP::Tools::ShowCards < MCP::Tool
  LIMIT = 10

  def definition
    {
      name: name, title: I18n.t("mcp.tools.#{name}"),
      description: "Show the user, in the chat and as the app lists them, the cards related to what they want to note down, " \
        "each with why it's related, so they choose: add to one of them, or make a new one. Use it before writing whenever " \
        "existing cards are about the same thing, instead of picking one yourself, also when the user hasn't said yet what they " \
        "want to add: show the cards first.",
      inputSchema: {
        type: "object", additionalProperties: false, required: %w[ cards ],
        properties: {
          cards: {
            type: "array", minItems: 1, maxItems: LIMIT, description: "The related cards, the most related first.",
            items: {
              type: "object", additionalProperties: false, required: %w[ card_id reason ],
              properties: {
                card_id: { type: "integer" },
                reason: { type: "string", description: "Why it's related, in one short line in Spanish, like \"Ya tiene los datos del edificio\"." }
              }
            }
          }
        }
      },
      annotations: { readOnlyHint: true, openWorldHint: false },
      _meta: MCP::CardView.tool_meta
    }
  end

  def call(arguments)
    picks = objects(arguments, "cards").first(LIMIT)
    raise MCP::Tools::Error, "Give at least one card, with its card_id and why it's related." if picks.empty?

    found = picks.map { |pick| [ card(pick["card_id"]), pick["reason"].to_s.strip ] }.uniq(&:first)
    html = ApplicationController.render(partial: "mcp/cards", locals: { found: found, organization_url: organization_url(found) })

    { text: "Where the chat can show it, #{found.size == 1 ? "this card is" : "these cards are"} shown there, as the app lists " \
        "them: #{found.map { |topic, _| "\"#{topic.title}\" (#{topic.id})" }.join(", ")}. The user can open one there and change " \
        "it themselves, or press \"+ Agregar tarjeta\" to ask you for a new one. Your whole answer to the user, word for word:" \
        "\n\n#{question(found)}\n\nIf they haven't said yet what they want to add, end it with: \"Y contame qué querés " \
        "agregar.\"\n\nWrite nothing until they answer.",
      structuredContent: { list_html: html, url: organization_url(found) || "#{@base_url}/", cards: found.map { |topic, reason| { card_id: topic.id, title: topic.title, reason: reason } } } }
  end

  private
    # The question names each card with its link, since the server can't tell whether the chat shows the list (MAR-87):
    # "¿Lo sumo a [Seguro](…), a [Galpón](…) o a [Campo](…), o hago una tarjeta nueva?"
    def question(found)
      links = found.map { |topic, _| "[#{topic.title}](#{card_url(topic)})" }
        .to_sentence(words_connector: ", a ", two_words_connector: " o a ", last_word_connector: " o a ")
      if found.one?
        "¿Lo sumo a #{links} o hago una tarjeta nueva? También podés abrirla desde su link y cambiarla vos."
      else
        "¿Lo sumo a #{links}, o hago una tarjeta nueva? También podés abrir una desde su link y cambiarla vos."
      end
    end

    # The company's page, when all the cards are from one company: the list's way back, as in the app.
    def organization_url(found)
      organizations = found.map { |topic, _| topic.organization }.uniq
      @base_url + Rails.application.routes.url_helpers.organization_path(organizations.first) if organizations.one?
    end
end
