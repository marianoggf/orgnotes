# Videos. Their labels stay empty.
class Block::Video < Block
  self.shape = :files

  def peek
    ""
  end
end
