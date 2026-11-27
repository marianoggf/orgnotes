class Assistant::Tools::AddBlock
  def initialize(conversation)
    @conversation = conversation
  end

  def definition
    {
      name: "add_block",
      description: "Add a block to the card. Give its content in the field that matches its type.",
      input_schema: {
        type: "object", additionalProperties: false, required: %w[ type ],
        properties: {
          type: { type: "string", enum: Assistant::Tools::WRITABLE }, **Assistant::Tools::CONTENT,
          before: { type: "string", description: "The id of the block to put it before. Leave it out to add it at the end." }
        }
      }
    }
  end

  def call(input)
    draft = @conversation.draft
    raise Assistant::Tools::Error, "\"#{input["type"]}\" isn't a type you can add." unless Assistant::Tools::WRITABLE.include?(input["type"])

    before = @conversation.block(input["before"]) if input["before"].present?
    block = draft.blocks.new(type: Block.class_for(input["type"]).name)
    block.assistant_content = input
    raise Assistant::Tools::Error, "A #{input["type"]} block takes its content, and it was empty." if block.empty?

    block.save!
    block.move_to(before.position) if before
    @conversation.show_block(block, before: before, added: true)
    "Added. Its id is #{block.id}."
  end
end
