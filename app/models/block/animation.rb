# A card's narrated video, made with "Hacer un video" (Topic::Animation, decision 92): scenes of HTML that move under
# a voice, as the frequent questions' videos. Its content is the script (Topic::Animation::Script): each scene with
# its technique, what the voice says and when, and what it shows; the voice's audio and the card's pictures it shows
# are its files. It can't be written, by hand or by the assistant: it's moved or removed as a whole.
class Block::Animation < Block
  self.shape = :script

  def self.blob_ids_in(content)
    [ content["audio"], *content["scenes"].to_a.map { |scene| scene["picture"] } ].compact
  end

  def audio
    files.blobs.find { |blob| blob.id == content["audio"] }
  end

  def peek
    ""
  end
end
