# Offers, from the widget, a proposal to tidy up the organization's cards (MAR-7): a button under the answer opens it
# (Assistant::Message#reorganization_offer). It changes nothing itself: the widget only reads.
class Assistant::Tools::OfferReorganization
  def initialize(conversation)
    @conversation = conversation
  end

  def definition
    {
      name: "offer_reorganization",
      description: "Leave a button under your answer that opens a proposal to tidy up the organization's cards: join, split, " \
        "create, rename, reorder or suggest deleting them. Call it when the user asks to tidy up, order, clean up or reorganize the cards.",
      input_schema: {
        type: "object", additionalProperties: false,
        properties: {
          instruction: { type: "string", description: "What the user asked for, in Spanish, with what they said to keep in mind, for the assistant that makes the proposal." }
        }
      }
    }
  end

  def call(_input)
    "Offered: a button under your answer opens the proposal for #{@conversation.organization.name}."
  end
end
