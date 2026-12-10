# A card opened from the list show_cards puts in the chat (MCP::CardView): its page and its form, as create_card and
# edit_card give them, for the user to read it and change it there. Only the view calls it (its visibility is the view's alone): Claude reads
# cards with read_card, which shows nothing in the chat.
class MCP::Tools::OpenCard < MCP::Tool
  def definition
    {
      name: name, title: I18n.t("mcp.tools.#{name}"),
      description: "Only for the cards' view in the chat, when the user opens a card from the list: never call it yourself.",
      inputSchema: { type: "object", additionalProperties: false, required: %w[ card_id ], properties: { card_id: { type: "integer" } } },
      annotations: { readOnlyHint: true, openWorldHint: false },
      _meta: MCP::CardView.tool_meta(%w[ app ])
    }
  end

  def call(arguments)
    topic = card(arguments["card_id"])
    with_view("#{@user.name} opened \"#{topic.title}\" from the list, to change it in the chat. #{standing(topic)}", topic)
  end
end
