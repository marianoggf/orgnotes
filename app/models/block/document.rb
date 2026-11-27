# Documents (PDFs, Word files…), each with the name it shows.
class Block::Document < Block
  self.shape = :files

  private
    def accepts?(content_type)
      true
    end
end
