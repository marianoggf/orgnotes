module ReorganizationsHelper
  # The parts a change's miniature card shows (MAR-7).
  SHOWN = 4

  # A part in a line, for a change's miniature cards: its words, or its type's name when it has none, with a clip when
  # it holds files.
  def reorganization_line(block)
    text = block.peek.presence || t("blocks.types.#{block.type_key}")
    block.shape.in?(%i[ files script ]) ? safe_join([ icon(:attach), text.truncate(48) ]) : text.truncate(64)
  end
end
