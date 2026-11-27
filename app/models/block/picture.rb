# Pictures, each with an optional caption.
class Block::Picture < Block
  self.shape = :files

  def peek
    ""
  end

  private
    def accepts?(content_type)
      content_type.to_s.start_with?("image/")
    end
end
