# A date and what happened, or is due, that day. The date is free text, as the user writes it ("15 ene 2027").
class Block::Event < Block
  self.shape = :rows

  private
    def line_of(date, what)
      [ date, what ].compact_blank.join(": ")
    end
end
