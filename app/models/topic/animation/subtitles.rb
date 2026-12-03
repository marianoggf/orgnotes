# The subtitles of a card's video (decision 100): what the voice says, in pieces of up to two lines, each on screen
# while it's said. Piper doesn't say when each word is said, but the voice says each scene's sentence on its own,
# between a moment of silence before and a longer one after (Voice::BEFORE, Voice::AFTER), so a sentence's pieces share
# that time by how long each is. The first shows from the scene's start and the last until its end, so a subtitle is
# never missing while a scene is on.
class Topic::Animation::Subtitles
  # Characters a piece holds at most: two lines at the video's size.
  PIECE = 78

  Line = Data.define(:text, :from, :to)

  # `script` is a video's script as Topic::Animation::Script#kept wrote it.
  def initialize(script)
    @scenes = Array(script["scenes"])
  end

  def lines
    @scenes.flat_map { |scene| lines_of(scene) }
  end

  # A sentence cut at its words into pieces of PIECE characters at most, and after a comma or a stop once a piece is
  # past half that, so a piece ends where the voice pauses when it can.
  def self.pieces(sentence)
    sentence.to_s.split.each_with_object([ +"" ]) do |word, pieces|
      pieces << +"" if pieces.last.present? && pieces.last.size + 1 + word.size > PIECE
      pieces.last << " " if pieces.last.present?
      pieces.last << word
      pieces << +"" if word.match?(/[.,:;?!]\z/) && pieces.last.size > PIECE / 2
    end.reject(&:empty?)
  end

  private
    def lines_of(scene)
      pieces = self.class.pieces(scene["says"])
      start, length = scene["start"].to_f, scene["length"].to_f
      spoken_from = start + Topic::Animation::Voice::BEFORE
      spoken = [ length - Topic::Animation::Voice::BEFORE - Topic::Animation::Voice::AFTER, 0 ].max
      total, said = pieces.sum(&:size).to_f, 0
      pieces.map.with_index do |piece, index|
        from = index.zero? ? start : spoken_from + spoken * said / total
        said += piece.size
        to = index == pieces.size - 1 ? start + length : spoken_from + spoken * said / total
        Line.new(text: piece, from: from.round(3), to: to.round(3))
      end
    end
end
