module AssistantHelper
  # What the assistant says. On the frequent questions it points to a question as [[key]], which becomes a link that
  # opens it on the page; a key that isn't a question stays as it was written.
  def assistant_text(message)
    return message.text unless message.conversation.on_faq?

    questions = t("faqs.show.questions")
    safe_join(message.text.to_s.split(/(\[\[\w+\]\])/).map do |part|
      key = part[/\A\[\[(\w+)\]\]\z/, 1]&.to_sym
      if questions.key?(key)
        link_to questions.dig(key, :question), "##{key}", class: "ai-faq-link", data: { action: "faq#show", faq_id_param: key }
      else
        part
      end
    end)
  end

  # The cards the widget offers under its answer (Assistant::Message#offers): "Actualizar «title»", or "Crear
  # tarjeta". Each opens the card's form, as the pencil or "+ Agregar tarjeta" would, with the instruction in its
  # field, to send if they want.
  def assistant_offers(message)
    offers = message.offers
    reorganization = message.reorganization_offer if Setting.proposals?
    return if offers.empty? && reorganization.nil?

    organization = message.conversation.organization
    tag.div class: "ai-offers" do
      buttons = offers.map do |offer|
        topic = offer[:topic]
        label = topic ? t("assistant.offer.update", title: topic.title.presence || t("untitled")) : t("assistant.offer.create")
        button_to label, organization_topics_path(organization), params: { original_id: topic&.id, instruction: offer[:instruction] }.compact, class: "btn ai-offer"
      end
      # The proposal to tidy up the cards (MAR-7), which opens with what the user asked for.
      if reorganization
        buttons << button_to(organization_reorganization_path(organization), params: { instruction: reorganization.presence }.compact, class: "btn ai-offer",
          form: { data: reorganization_confirm(organization) }) do
          safe_join([ icon(:spark), t("assistant.offer.reorganize") ])
        end
      end
      safe_join(buttons)
    end
  end
end
