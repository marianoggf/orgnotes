# "Descartar" on an unpublished card, "Eliminar" on a published one, pressed on the card's view in the chat
# (MCP::CardView) and confirmed there: the card goes with all its versions, as "Eliminar tarjeta" does in the app. Only
# the user deletes, never Claude (decision 86): hosts keep the tool from Claude, and it takes a key that comes only in
# the view's structuredContent, given only to whoever may delete the card (Topic#deletable_by?).
class MCP::Tools::DeleteCard < MCP::Tool
  def definition
    {
      name: name, title: I18n.t("mcp.tools.#{name}"),
      description: "Only for the card's view in the chat, when the user presses \"Descartar\" or \"Eliminar\" and confirms: never call it yourself.",
      inputSchema: {
        type: "object", additionalProperties: false, required: %w[ delete_key ],
        properties: { delete_key: { type: "string", description: "The key the view was given with the card." } }
      },
      annotations: { readOnlyHint: false, destructiveHint: true, idempotentHint: true, openWorldHint: false },
      _meta: MCP::CardView.tool_meta(%w[ app ])
    }
  end

  def call(arguments)
    topic = cards.find_signed(arguments["delete_key"].to_s, purpose: :delete)
    raise MCP::Tools::Error, "Only the card's view can delete it, when whoever created it presses \"Descartar\" or \"Eliminar\"." unless topic&.deletable_by?(@user)

    topic.soft_delete
    "#{@user.name} deleted \"#{topic.title}\" from its view in the chat, with all its versions: it's gone, so don't read or edit it again."
  end
end
