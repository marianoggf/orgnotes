# One scene of the introductory video: what it says, when it starts in the video, how long it lasts, and when each of
# its words is said.
class IntroVideo::Scene
  # Where a move of the scene starts, as its view writes it: a word the scene says ("papel"), its second time
  # ("tarjeta#2"), the end of the word ("papel$") or of everything the scene says ("$"), and seconds from there
  # ("papel+0.3", "$-0.5", or "+1" from the scene's start).
  ANCHOR = /\A(?:(?<word>[\p{L}\p{N}]+)(?:#(?<nth>\d+))?)?(?<end>\$)?(?<shift>[+-]\d+(?:\.\d+)?)?\z/

  # enters and leaves: which way the scene slides in and away, "in" or "out" (IntroVideo#slide), or nil when it fades.
  attr_reader :key, :title, :says, :start, :length, :enters, :leaves

  # A word as it is looked for: without its punctuation or its capitals.
  def self.plain(word)
    word.downcase.gsub(/[^\p{L}\p{N}]/, "")
  end

  def initialize(key:, title:, says:, start:, length:, words:, enters: nil, leaves: nil, cues: nil)
    @key, @title, @says, @start, @length, @words, @enters, @leaves, @cues = key, title, says, start, length, words, enters, leaves, cues
  end

  # When the scene's demo is how far into its loop (IntroVideo::CUES): [ seconds from the scene's start, percent ],
  # one after the other. None when the demo just plays through.
  def cues
    @cues&.map { |anchor, percent| [ at(anchor), percent ] }
  end

  # The seconds from the scene's start to the anchor. A word the scene doesn't say is an error: the view asked for
  # a sentence that changed.
  def at(anchor = "")
    found = ANCHOR.match(anchor) or raise ArgumentError, "#{anchor.inspect} is not an anchor of a scene"
    spot =
      if found[:word]
        @words[index(found)]
      elsif found[:end]
        @words.last
      else
        [ nil, start, start ]
      end

    ((found[:end] ? spot[2] : spot[1]) - start + found[:shift].to_f).round(3)
  end

  # What the scene says from one word to another, both anchors: each word as it is written, without the quotes or
  # the comma around it, and the seconds from the scene's start it is said at.
  def said(from, to)
    first, last = [ from, to ].map { |anchor| index(ANCHOR.match(anchor)) }
    says.split.zip(@words)[first..last].map { |written, (_, at, _)| [ written.delete(%(",)), (at - start).round(3) ] }
  end

  # When the voice is speaking in the scene: [ the seconds from the scene's start a stretch of speech starts at, how
  # long it lasts ], one for each run of words with no pause longer than gap between them.
  def phrases(gap = 0.12)
    @words.slice_when { |before, after| after[1] - before[2] > gap }.map do |words|
      [ (words.first[1] - start).round(3), (words.last[2] - words.first[1]).round(3) ]
    end
  end

  private
    # Where in the scene's words the word of an anchor is.
    def index(found)
      @words.each_index.select { |index| @words[index].first == found[:word] }[found[:nth].to_i.clamp(1..) - 1] or
        raise ArgumentError, "The scene #{key.inspect} doesn't say #{found[:word].inspect}#{" #{found[:nth]} times" if found[:nth]}"
    end
end
