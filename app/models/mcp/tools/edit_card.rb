# Changes a card the user sees: its title, its kind, and its blocks added, rewritten, removed or moved, all at once or
# not at all. The change is one version in the card's history, so it can be undone in the app (Topic#revise).
# Someone else's unpublished card can't be seen, so it can't be changed either.
class MCP::Tools::EditCard < MCP::Tool
  ACTIONS = %w[ add replace remove move ].freeze

  def definition
    {
      name: name, title: I18n.t("mcp.tools.#{name}"),
      description: "Change a card: its title, its kind, and its blocks, with a list of changes applied in order, all of them or " \
        "none. add: a new block (type and content), at the end or before the block_id in `before`. replace: the whole new " \
        "content of a text, list, todo, people, event, link, number or place block, keeping its type and place; send all of " \
        "it, not only what changes. remove: take a block off. move: put a block before the one in `before`, or at the end " \
        "without it. Read the card first (read_card) for its block_ids, and ask the user when it isn't clear what to change. " \
        "Each call is one version in the card's history, which can be undone in Affari Ferrari. Changes to a published card are " \
        "seen by everyone at once. Returns the card as it ends up, with its link.",
      inputSchema: {
        type: "object", additionalProperties: false, required: %w[ card_id ],
        properties: {
          card_id: { type: "integer" },
          title: { type: "string", description: "A new title. Leave it out to keep it." },
          kind: { type: "string", enum: kind_names, description: "A new kind. Leave it out to keep it." },
          changes: {
            type: "array", description: "Changes to its blocks, in order.",
            items: {
              type: "object", additionalProperties: false, required: %w[ action ],
              properties: {
                action: { type: "string", enum: ACTIONS },
                block_id: { type: "integer", description: "The block to replace, remove or move." },
                before: { type: "integer", description: "For add and move: the block_id to put it before. Leave it out for the end." },
                type: { type: "string", enum: Assistant::Tools::WRITABLE, description: "For add: the new block's type." },
                **Assistant::Tools::CONTENT
              }
            }
          }
        }
      },
      annotations: { readOnlyHint: false, destructiveHint: true, idempotentHint: false, openWorldHint: false },
      _meta: MCP::CardView.tool_meta
    }
  end

  def call(arguments)
    topic = card(arguments["card_id"])
    changes = objects(arguments, "changes")
    if arguments["title"].nil? && arguments["kind"].blank? && changes.empty?
      raise MCP::Tools::Error, "Nothing to change: give a title, a kind or changes to its blocks."
    end

    changed = topic.revise do
      change_title(topic, arguments["title"]) unless arguments["title"].nil?
      topic.update!(kind: kind(arguments["kind"])) if arguments["kind"].present?
      changes.each.with_index(1) do |change, number|
        apply(topic, change)
      rescue MCP::Tools::Error => error
        raise MCP::Tools::Error, "Change #{number} (#{change["action"]}): #{error.message} Nothing was changed."
      end
    end
    done = changed ? "Changed \"#{topic.title}\", as a new version in its history." : "Nothing changed: the card already was like that."
    with_view("#{done} #{standing(topic)}\n#{reply(topic, "actualizada")}\n#{card_json(topic.reload).to_json}", topic)
  end

  private
    def change_title(topic, title)
      raise MCP::Tools::Error, "A card's title can't be empty." if title.to_s.strip.empty?

      topic.update!(title: title.to_s.strip)
    end

    def apply(topic, change)
      case change["action"]
      when "add"
        before = block(topic, change["before"]) if change["before"].present?
        added = new_block(topic, change).tap(&:save!)
        added.move_to(place_before(topic, added, before)) if before
      when "replace"
        replace(block(topic, change["block_id"]), change)
      when "remove"
        block(topic, change["block_id"]).destroy!
      when "move"
        moved = block(topic, change["block_id"])
        before = block(topic, change["before"]) if change["before"].present?
        moved.move_to(before ? place_before(topic, moved, before) : topic.blocks.count)
      else
        raise MCP::Tools::Error, "\"#{change["action"]}\" isn't an action. They are: #{ACTIONS.join(", ")}."
      end
    end

    def replace(block, change)
      raise MCP::Tools::Error, "Picture, video, audio and document blocks can't be rewritten." unless Assistant::Tools::WRITABLE.include?(block.type_key)

      block.assistant_content = change
      raise MCP::Tools::Error, "That would leave block #{block.id} empty. Remove it instead." if block.empty?

      block.save!
    end

    def block(topic, id)
      topic.blocks.find_by(id: id.to_s) || raise(MCP::Tools::Error,
        "The card has no block #{id}. Its blocks: #{topic.blocks.map { |block| "#{block.id} (#{block.type_key})" }.join(", ").presence || "none"}.")
    end

    # The position that puts a block right before `before`, counted among the card's other blocks.
    def place_before(topic, moved, before)
      topic.blocks.where.not(id: moved.id).ordered.ids.index(before.id) + 1
    end
end
