class Assistant::Tools::SetTitle
  def initialize(conversation)
    @conversation = conversation
  end

  def definition
    {
      name: "set_title",
      description: "Set the card's title. Call it when the card has no title yet and you can tell what it's about, or when the user asks for one.",
      input_schema: { type: "object", properties: { title: { type: "string" } }, required: %w[ title ], additionalProperties: false }
    }
  end

  def call(input)
    @conversation.draft.update!(title: input["title"].to_s.strip)
    @conversation.show_title
    "Title set."
  end
end
