# Asks the user a question from the card form. Like request_file it isn't run: the run stops on it, the question
# shows in a bubble over the card, and what the user writes next in the field comes back as its answer
# (Assistant::Conversation#ask).
class Assistant::Tools::Ask
  def initialize(conversation)
    @conversation = conversation
  end

  def definition
    {
      name: "ask",
      description: "Ask the user one short question when you can't tell what they want. They see it above the field and answer " \
        "there; their answer comes back as this tool's result, with the card as it is then.",
      input_schema: {
        type: "object", additionalProperties: false, required: %w[ question ],
        properties: { question: { type: "string", description: "One short question in Spanish." } }
      }
    }
  end
end
