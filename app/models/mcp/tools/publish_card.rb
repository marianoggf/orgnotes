# "Publicar", pressed on the card's view in the chat (MCP::CardView): everyone sees the card from then on, as the
# button on its page does. Only the user publishes (decision 58), never Claude: hosts keep the tool from Claude (its
# visibility is the view's alone), and it takes a key that comes only in create_card's and edit_card's
# structuredContent, which is meant for the view, not for Claude's context. (Claude Desktop didn't hand the view the
# answer's _meta, where the key was first.)
class MCP::Tools::PublishCard < MCP::Tool
  def definition
    {
      name: name, title: I18n.t("mcp.tools.#{name}"),
      description: "Only for the card's view in the chat, when the user presses \"Publicar\": never call it yourself.",
      inputSchema: {
        type: "object", additionalProperties: false, required: %w[ publish_key ],
        properties: { publish_key: { type: "string", description: "The key the view was given with the card." } }
      },
      annotations: { readOnlyHint: false, destructiveHint: false, idempotentHint: true, openWorldHint: false },
      _meta: MCP::CardView.tool_meta(%w[ app ])
    }
  end

  def call(arguments)
    topic = cards.where(creator: @user).find_signed(arguments["publish_key"].to_s, purpose: :publish) ||
      raise(MCP::Tools::Error, "Only the card's view can publish it, when its creator presses \"Publicar\".")

    topic.make_public unless topic.published?
    with_view("#{@user.name} published \"#{topic.title}\": everyone sees it now. Its link: #{card_url(topic)}", topic)
  end
end
