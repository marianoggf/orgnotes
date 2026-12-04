module ReorganizationsHelper
  # The parts a change's miniature card shows (MAR-7).
  SHOWN = 4

  # A part in a line, for a change's miniature cards: its words, or its type's name when it has none, with a clip when
  # it holds files.
  def reorganization_line(block)
    text = block.peek.presence || t("blocks.types.#{block.type_key}")
    block.shape.in?(%i[ files script ]) ? safe_join([ icon(:attach), text.truncate(48) ]) : text.truncate(64)
  end

  # What the form that asks for one carries, so it asks first in the modal (shared/confirm), as a warning: it reads
  # every card and its files, and that costs.
  def reorganization_confirm
    scope = "organizations.reorganizations.confirm"
    { turbo_confirm: t("#{scope}.message"), confirm_title: t("#{scope}.title"), confirm_button: t("#{scope}.button"), confirm_tone: "warning",
      confirm_html: t("#{scope}.message_html") }
  end
end
