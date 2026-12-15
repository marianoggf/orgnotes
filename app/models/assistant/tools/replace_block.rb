class Assistant::Tools::ReplaceBlock
  def initialize(conversation)
    @conversation = conversation
  end

  def definition
    {
      name: "replace_block",
      description: "Replace the whole content of a text, list, todo, people, event, link, number or place block the card already has, " \
        "keeping its type and its place. Use it to change, tick, add to or take from a block: send the block's full new content.",
      input_schema: {
        type: "object", additionalProperties: false, required: %w[ block_id ],
        properties: { block_id: { type: "string" }, **Assistant::Tools::CONTENT }
      }
    }
  end

  def call(input)
    block = @conversation.block(input["block_id"])
    raise Assistant::Tools::Error, "Picture, video, audio and document blocks can't be rewritten." unless Assistant::Tools::WRITABLE.include?(block.type_key)

    block.assistant_content = input
    raise Assistant::Tools::Error, "That would leave the block empty. Use remove_block to take it off." if block.empty?

    block.save!
    @conversation.show_block(block)
    "Replaced."
  end
end
