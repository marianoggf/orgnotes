class MCP::Tools::ListOrganizations < MCP::Tool
  def definition
    {
      name: name, title: I18n.t("mcp.tools.#{name}"),
      description: "List the family's companies in Affari Ferrari: each one's organization_id (what the other tools take), name, tagline " \
        "and how many cards the user sees in it; and the kinds a card can have. Start here when you don't know the companies yet.",
      inputSchema: { type: "object", properties: {}, additionalProperties: false },
      annotations: { readOnlyHint: true, openWorldHint: false }
    }
  end

  def call(_arguments)
    counts = cards.group(:organization_id).count
    {
      organizations: Organization.alphabetically.map do |organization|
        { organization_id: organization.slug, name: organization.name, tagline: organization.tagline, cards: counts[organization.id].to_i }
      end,
      kinds: kind_names
    }.to_json
  end
end
