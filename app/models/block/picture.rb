# Pictures, each with an optional caption.
class Block::Picture < Block
  self.shape = :files

  def peek
    ""
  end
end
