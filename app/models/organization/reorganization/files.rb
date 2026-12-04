# What the assistant is given of the cards' files to propose a reorganization: their PDFs and pictures as they are,
# and what their Word and text files say, read as a card's video reads them (Topic::Animation::Files), within what
# one request carries. Each goes after a line naming its card and its part, so the assistant knows whose it is. It
# costs: the page warns before asking for one.
class Organization::Reorganization::Files < Topic::Animation::Files
  def initialize(cards)
    @cards = cards
  end

  private
    def listed
      pictures = 0
      @cards.flat_map do |card|
        card.blocks.select { |block| block.is_a?(Block::Document) || block.is_a?(Block::Picture) }.flat_map do |block|
          block.files_with_labels.filter_map do |blob, _label|
            next if block.is_a?(Block::Picture) && (pictures += 1) > PICTURES

            [ "Card \"#{card.title}\" (topic_id #{card.id}), block #{block.id}, file \"#{blob.filename}\":", blob ]
          end
        end
      end
    end
end
