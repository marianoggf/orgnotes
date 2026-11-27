# A figure with its unit ("$36 M") and what it measures.
class Block::Number < Block
  self.shape = :rows

  private
    def line_of(figure, what)
      [ figure, what ].compact_blank.join(" ")
    end
end
