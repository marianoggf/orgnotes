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

  def initialize(key:, title:, says:, start:, length:, words:, enters: nil, leaves: nil)
    @key, @title, @says, @start, @length, @words, @enters, @leaves = key, title, says, start, length, words, enters, leaves
  end

  # The seconds from the scene's start to the anchor. A word the scene doesn't say is an error: the view asked for
  # a sentence that changed.
  def at(anchor = "")
    found = ANCHOR.match(anchor) or raise ArgumentError, "#{anchor.inspect} is not an anchor of a scene"
    spot =
      if found[:word]
        @words.select { |word, _, _| word == found[:word] }[found[:nth].to_i.clamp(1..) - 1] or
          raise ArgumentError, "The scene #{key.inspect} doesn't say #{found[:word].inspect}#{" #{found[:nth]} times" if found[:nth]}"
      elsif found[:end]
        @words.last
      else
        [ nil, start, start ]
      end

    ((found[:end] ? spot[2] : spot[1]) - start + found[:shift].to_f).round(3)
  end

  # The scene's sentences for the subtitles, each with when it starts and ends in the video.
  def lines
    @words.zip(says.split).slice_after { |_, said| said.match?(/[.?!]\z/) }.map do |sentence|
      { text: sentence.map(&:last).join(" "), from: sentence.first.first[1], to: sentence.last.first[2] }
    end
  end
end
