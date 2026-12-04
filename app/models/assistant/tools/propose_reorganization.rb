# Writes the list of changes a reorganization proposes for the organization's cards (MAR-7), in place of the one
# before, and redraws it on its page. It changes no card: the user picks which changes to apply.
class Assistant::Tools::ProposeReorganization
  BLOCK = {
    type: "object", additionalProperties: false,
    description: "A part of the card: a part the cards already have, by its block_id (it moves here as it is, files too), or a new " \
      "one you write, by its type and content.",
    properties: {
      block_id: { type: "string", description: "A part the cards have, to put here as it is." },
      type: { type: "string", enum: Assistant::Tools::WRITABLE, description: "For a part you write: its type." },
      **Assistant::Tools::CONTENT
    }
  }.freeze

  def initialize(conversation)
    @conversation = conversation
  end

  def definition
    {
      name: "propose_reorganization",
      description: "Write your proposal: a one-line summary of what you found, and the changes, in the order to show them. It " \
        "replaces the proposal you made before, so give the whole list every time. It changes no card.",
      input_schema: {
        type: "object", additionalProperties: false, required: %w[ summary changes ],
        properties: {
          summary: { type: "string", description: "One or two short sentences in Spanish: how many cards, what you found, what you propose." },
          changes: {
            type: "array",
            items: {
              type: "object", additionalProperties: false, required: %w[ verb what why ],
              properties: {
                verb: { type: "string", enum: Organization::Reorganization::VERBS },
                what: { type: "string", description: "What it does in a few words, with the cards' titles in «», like «Contactos del contador» + «Estudio contable Pérez»." },
                why: { type: "string", description: "Why, in one or two short sentences in Spanish." },
                cards: {
                  type: "array",
                  description: "For merge, split, create and rename: how each card the change touches ends up.",
                  items: {
                    type: "object", additionalProperties: false,
                    properties: {
                      topic_id: { type: "string", description: "A card there is. Leave it out for a new card." },
                      new_card: { type: "string", description: "For a new card: a key of yours, like \"n1\", to put it in a reorder." },
                      title: { type: "string", description: "Its new title. Leave it out to keep the one it has." },
                      kind: { type: "string", description: "Its new kind. Leave it out to keep the one it has." },
                      blocks: { type: "array", items: BLOCK, description: "All its parts, in order, when they change: an empty list leaves it empty. Leave it out to keep them." }
                    }
                  }
                },
                order: { type: "array", items: { type: "string" }, description: "For reorder: every card's topic_id, and new_card keys, in the new order." },
                topic_id: { type: "string", description: "For delete: the card to suggest deleting." }
              }
            }
          }
        }
      }
    }
  end

  def call(input)
    @conversation.reorganization.propose(input["summary"], input["changes"])
    "Proposed: the user sees #{input["changes"].size} changes and picks which to apply."
  rescue Organization::Reorganization::Invalid => error
    raise Assistant::Tools::Error, error.message
  end
end
