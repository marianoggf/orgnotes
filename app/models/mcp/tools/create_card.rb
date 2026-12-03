# Creates a card in a company, unpublished and the user's: only they see it until they press "Publicar" on its page
# (decision 54). Its first version is kept, so the changes after it can be undone in the app.
class MCP::Tools::CreateCard < MCP::Tool
  def definition
    {
      name: name, title: I18n.t("mcp.tools.#{name}"),
      description: "Create a card in one of the companies: a title, a kind and its blocks, in order, all in Spanish. It's created " \
        "unpublished: only the user sees it until they press \"Publicar\" on its page in Affari Ferrari. Before calling it, make sure " \
        "of the company and of what goes in (ask when it isn't clear), and that the card isn't already there (search_cards, " \
        "read_organization). Returns the card with its link: give the link to the user and remind them it's unpublished.",
      inputSchema: {
        type: "object", additionalProperties: false, required: %w[ organization_id title blocks ],
        properties: {
          organization_id: { type: "string", enum: Organization.alphabetically.pluck(:slug), description: "From list_organizations." },
          title: { type: "string", description: "Short, in Spanish." },
          kind: { type: "string", enum: kind_names, description: "What the card is about. #{kind_names.first} when none fits better." },
          blocks: { type: "array", items: block_schema, description: "The card's blocks, in order. One good block is better than several small ones." }
        }
      },
      annotations: { readOnlyHint: false, destructiveHint: false, idempotentHint: false, openWorldHint: false },
      _meta: MCP::CardView.tool_meta
    }
  end

  def call(arguments)
    organization = organization(arguments["organization_id"])
    title = arguments["title"].to_s.strip
    raise MCP::Tools::Error, "A card needs a title." if title.empty?

    topic = Topic.transaction do
      organization.topics.create!(title: title, kind: kind(arguments["kind"]), draft: false, published: false, creator: @user).tap do |created|
        objects(arguments, "blocks").each { |input| new_block(created, input).save! }
        created.blocks.reset
        created.keep_version
      end
    end
    with_view("Created \"#{topic.title}\" in #{organization.name}. #{standing(topic)}\n#{reply(topic, "creada en #{organization.name}")}\n#{card_json(topic).to_json}", topic)
  end
end
