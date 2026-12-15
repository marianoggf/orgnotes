# Offers, from the widget, to put on a card what the user told that the cards don't have: a button under the answer
# opens the card's form, or a new card's, with the instruction already in its field for the assistant there, to send
# if they want (Assistant::Message#offers). A file the user uploaded in the conversation can go along, waiting in the
# field with the instruction (MAR-139). It changes nothing itself: the widget only reads.
class Assistant::Tools::OfferCard
  def initialize(conversation)
    @conversation = conversation
  end

  def definition
    {
      name: "offer_card",
      description: "Leave a button under your answer that opens a card's form with an instruction already written in its field, for " \
        "the assistant there, which the user sends if they want. Call it when the user tells you something about the organization " \
        "that its cards don't have or that contradicts them, never for a plain question. Give the topic_id of the card it belongs " \
        "in, or leave it out to offer a new card when none fits. One call per card, #{Assistant::Message::OFFERS} at most. When a " \
        "file the user uploaded here belongs on that card, name it in files: it goes along, for the card's assistant to put there.",
      input_schema: {
        type: "object", additionalProperties: false, required: %w[ instruction ],
        properties: {
          topic_id: { type: "string", description: "The card to update. Leave it out for a new card." },
          files: {
            type: "array", items: { type: "string" },
            description: "The names of the files the user uploaded in this conversation that belong on the card, as they came. Leave it out when none does."
          },
          instruction: {
            type: "string",
            description: "What to tell the card's assistant, in Spanish, as the user would say it, with every fact they gave " \
              "(\"Agregá que el contador ahora es Juan Pérez, desde marzo\")."
          }
        }
      }
    }
  end

  def call(input)
    raise Assistant::Tools::Error, "Give the instruction for the card's assistant." if input["instruction"].to_s.strip.empty?
    names = Array(input["files"]).map { |name| name.to_s.strip }
    uploaded = @conversation.uploaded.keys
    if (missing = (names - uploaded).first)
      raise Assistant::Tools::Error, "No file called \"#{missing}\" was uploaded. Uploaded: #{uploaded.join(", ").presence || "none"}."
    end

    with = [ "that instruction", names.map { |name| %("#{name}") }.join(", ").presence ].compact.join(" and ")
    return "Offered: a button under your answer opens a new card with #{with}." if input["topic_id"].blank?

    topic = @conversation.visible_topic(input["topic_id"]) or
      raise Assistant::Tools::Error, "#{@conversation.organization.name} has no card with topic_id \"#{input["topic_id"]}\"."
    "Offered: a button under your answer opens \"#{topic.title}\" with #{with}."
  end
end
