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
end
