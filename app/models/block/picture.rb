# A picture, with an optional caption, across the card.
class Block::Picture < Block
  self.shape = :files
  self.one_file = true

  def peek
    ""
  end

  private
    def accepts?(content_type)
      content_type.to_s.start_with?("image/")
    end
end
