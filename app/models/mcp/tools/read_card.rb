class MCP::Tools::ReadCard < MCP::Tool
  def definition
    {
      name: name, title: I18n.t("mcp.tools.#{name}"),
      description: "Read one card in full: its company, title, kind, whether it's published, its link and its blocks with their " \
        "block_id, which edit_card takes.",
      inputSchema: { type: "object", additionalProperties: false, required: %w[ card_id ], properties: { card_id: { type: "integer" } } },
      annotations: { readOnlyHint: true, openWorldHint: false }
    }
  end

  def call(arguments)
    card_json(card(arguments["card_id"])).to_json
  end
end
