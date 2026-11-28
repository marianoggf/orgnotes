class Assistant::Tools::SetKind
  def initialize(conversation)
    @conversation = conversation
  end

  def definition
    {
      name: "set_kind",
      description: "Set the card's kind, what the card is about. A new card starts as #{Kind.ordered.first.name}: call it when you can tell " \
        "another kind fits better, or when the user asks for one.",
      input_schema: {
        type: "object", required: %w[ kind ], additionalProperties: false,
        properties: { kind: { type: "string", enum: Kind.ordered.pluck(:name) } }
      }
    }
  end

  def call(input)
    kind = Kind.find_by(name: input["kind"]) or raise Assistant::Tools::Error, "There's no kind called #{input["kind"]}."
    @conversation.draft.update!(kind: kind)
    @conversation.show_kind
    "Kind set."
  end
end
