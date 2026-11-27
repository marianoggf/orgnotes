# Asks the user for a picture or a PDF. It isn't run like the others: the run stops on it, the question shows with
# an upload button, and the file comes back with the user's next message (Assistant::Conversation#ask).
class Assistant::Tools::RequestFile
  def initialize(conversation)
    @conversation = conversation
  end

  def definition
    {
      name: "request_file",
      description: "Ask the user to upload a picture or a PDF, and get it back to look at. Call it when what they ask depends on a photo, " \
        "a paper, a screenshot or a document you haven't been given. They see your `ask` next to an upload button.",
      input_schema: {
        type: "object", additionalProperties: false, required: %w[ kind ask ],
        properties: { kind: { type: "string", enum: %w[ image pdf ] }, ask: { type: "string", description: "One short sentence in Spanish asking for the file." } }
      }
    }
  end
end
