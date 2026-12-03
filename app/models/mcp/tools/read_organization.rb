class MCP::Tools::ReadOrganization < MCP::Tool
  def definition
    {
      name: name, title: I18n.t("mcp.tools.#{name}"),
      description: "Read a company in full: its profile and every card the user sees, in its order, with their blocks and links. " \
        "Unpublished cards are the user's own. Use it to find the card to change, to avoid creating one that's already there, " \
        "and to check a card against the others. When the user wants to note something down, show the cards about it with " \
        "show_cards.",
      inputSchema: {
        type: "object", additionalProperties: false, required: %w[ organization_id ],
        properties: { organization_id: { type: "string", description: "From list_organizations." } }
      },
      annotations: { readOnlyHint: true, openWorldHint: false }
    }
  end

  def call(arguments)
    organization = organization(arguments["organization_id"])
    topics = cards.where(organization: organization).ordered.includes(:organization, :kind, :creator, blocks: { files_attachments: :blob })
    organization.profile.merge(cards: topics.map { |topic| card_json(topic) }).to_json
  end
end
