# One change of a reorganization (Organization::Reorganization), read from what the assistant proposed: the cards it
# touches as they are now, and how each ends up, to show it and to apply it.
class Organization::Reorganization::Change
  # How a card ends up: one there is (`topic`) or a new one, `key` naming either; its title and kind when the change
  # gives them; and its parts when it gives them, each a block with the card it comes from, or nil when it's written.
  Result = Struct.new(:topic, :key, :title, :kind, :parts) do
    def merge(other)
      Result.new(topic, key, other.title || title, other.kind || kind, other.parts || parts)
    end

    def name
      title || topic&.title
    end

    def shown_kind
      kind || topic&.kind || Kind.ordered.first
    end

    def emptied?
      topic && parts&.empty?
    end
  end

  attr_reader :index, :data

  def initialize(reorganization, index, data)
    @reorganization, @index, @data = reorganization, index, data
  end

  def verb
    data["verb"]
  end

  def what
    data["what"]
  end

  def why
    data["why"]
  end

  def reorder?
    verb == "reorder"
  end

  # The cards it touches, as they are now.
  def before
    ids = data.fetch("cards", []).filter_map { |card| card["topic_id"].presence }
    ids << data["topic_id"] if verb == "delete"
    ids.uniq.filter_map { |id| cards[id] }
  end

  def results
    @results ||= data.fetch("cards", []).filter_map do |card|
      topic = cards[card["topic_id"]] if card["topic_id"].present?
      next if card["topic_id"].present? && topic.nil?

      kind = Kind.find_by(name: card["kind"]) if card["kind"].present?
      Result.new(topic, card["topic_id"].presence || card["new_card"], card["title"].presence, kind, card.key?("blocks") ? card["blocks"].filter_map { |block| part(block) } : nil)
    end
  end

  # The cards it leaves with nothing on them, which get the notice for whoever created them.
  def emptied
    results.select(&:emptied?).map(&:topic)
  end

  # The cards that end up with parts, the ones an emptied card's parts went to.
  def filled
    results.select { |result| result.parts.present? }
  end

  # The card it suggests deleting.
  def doomed
    cards[data["topic_id"]] if verb == "delete"
  end

  # Whether its user may delete the card it suggests deleting. Asked of the reorganization's user, not the request's:
  # the list is also drawn in a job, streamed to the page.
  def doomed_deletable?
    doomed.deletable_by?(@reorganization.user)
  end

  # Whether it moves or writes parts, to see beside the cards as they are now.
  def detailed?
    verb.in?(%w[ merge split create ]) && filled.any?
  end

  # The cards in the order it proposes, by their titles, new ones too.
  def ordered_titles
    new_titles = @reorganization.proposed.flat_map { |change| change.fetch("cards", []) }.select { |card| card["new_card"].present? }.to_h { |card| [ card["new_card"], card["title"] ] }
    data.fetch("order", []).filter_map { |id| cards[id]&.title.presence || new_titles[id] }
  end

  # Whether something it names isn't there any more: a card deleted, or a part gone with an edit, since it was proposed.
  def stale?
    named = data.fetch("cards", [])
    (named.filter_map { |card| card["topic_id"].presence } - cards.keys).any? ||
      named.flat_map { |card| Array(card["blocks"]).filter_map { |block| block["block_id"].presence } }.any? { |id| block(id).nil? } ||
      (verb == "delete" && doomed.nil?)
  end

  private
    def cards
      @reorganization.cards
    end

    def block(id)
      @blocks ||= cards.values.flat_map(&:blocks).index_by { |block| block.id.to_s }
      @blocks[id]
    end

    def part(block)
      if block["block_id"].present?
        found = block(block["block_id"])
        [ found, cards[found.topic_id.to_s] ] if found
      else
        written = Block.class_for(block["type"]).new
        written.assistant_content = block
        [ written, nil ]
      end
    end
end
