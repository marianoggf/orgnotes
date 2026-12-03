module TopicsHelper
  # Under a card's title: who created it and who made it as it is now, by their first names (decision 79). The
  # editor is left out when it's the creator, and either is left out when it isn't known. Nil when neither is.
  def authors_line(topic)
    creator, editor = topic.creator, topic.editor
    editor = nil if editor == creator
    parts = []
    parts << t("topics.show.created_by", name: creator.first_name) if creator
    parts << t(creator ? "topics.show.edited_by" : "topics.show.edited_by_alone", name: editor.first_name) if editor
    parts.join(" · ").presence
  end
end
