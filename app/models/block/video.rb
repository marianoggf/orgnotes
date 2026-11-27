# Videos. Their labels stay empty.
class Block::Video < Block
  self.shape = :files

  def peek
    ""
  end

  private
    def accepts?(content_type)
      content_type.to_s.start_with?("video/")
    end
end
