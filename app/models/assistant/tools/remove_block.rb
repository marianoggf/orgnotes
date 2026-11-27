class Assistant::Tools::RemoveBlock
  def initialize(conversation)
    @conversation = conversation
  end

  def definition
    {
      name: "remove_block",
      description: "Take a block off the card.",
      input_schema: { type: "object", properties: { block_id: { type: "string" } }, required: %w[ block_id ], additionalProperties: false }
    }
  end

  def call(input)
    block = @conversation.block(input["block_id"])
    block.destroy!
    @conversation.hide_block(block)
    "Removed."
  end
end
