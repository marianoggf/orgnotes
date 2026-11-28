# A video, across the card. Its label stays empty.
class Block::Video < Block
  self.shape = :files
  self.one_file = true

  def peek
    ""
  end

  private
    def accepts?(content_type)
      content_type.to_s.start_with?("video/")
    end
end
