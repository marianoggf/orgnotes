# The assistant's proposal to tidy up an organization's cards (MAR-7): a short list of changes, each to accept or not
# on its own, that are applied together and undone together.
#
# A change joins cards (merge), splits one (split), makes a new one (create), renames them (rename), puts the list in
# another order (reorder) or suggests deleting one (delete). It says how each card it touches ends up: its title, its
# kind and its parts. A part is one the cards already have, named by its id, which moves with its files to wherever
# the change puts it, or one the assistant writes. It never deletes a card: a card a change leaves empty, and one it
# suggests deleting, get a notice on their page for whoever created them (decision 86).
#
# Applying it saves one version of every card it touches, as an edit does, and ties them to it, so one undo takes them
# all back while none of them has changed since. It's asked for by one user, sees what they see, and while it waits
# it's theirs alone.
class Organization::Reorganization < ApplicationRecord
  VERBS = %w[ merge split create rename reorder delete ].freeze
  # The fewest cards a company needs for the note under its list to offer it.
  FEWEST = 6

  # What the assistant is told when what it proposes can't be applied.
  class Invalid < StandardError; end

  # Days the note under the list stops offering one once its × closes it, in that browser.
  OFFER_CLOSED_DAYS = 15

  belongs_to :organization
  belongs_to :user
  has_one :conversation, class_name: "Assistant::Conversation", dependent: :destroy
  # The versions of the cards it changed, which undoing it takes back.
  has_many :versions, class_name: "Topic::Version", dependent: :nullify

  scope :pending, -> { where(applied_at: nil) }
  scope :applied, -> { where.not(applied_at: nil).where(undone_at: nil) }

  # Asks the assistant for one, for `user`: what they asked for, or the default instruction. Returns the instruction,
  # to reply to.
  def self.start(organization, user, instruction = nil)
    transaction do
      reorganization = create!(organization: organization, user: user)
      reorganization.create_conversation!(user: user, organization: organization)
        .ask(instruction.presence || I18n.t("organizations.reorganizations.instruction"))
    end
  end

  # The cards it may touch: the saved ones its user sees, in the list's order.
  def cards
    @cards ||= organization.topics.saved.visible_to(user).ordered.includes(:kind, :creator, blocks: { files_attachments: :blob }).index_by { |topic| topic.id.to_s }
  end

  # What the assistant reads of its cards' files (Files): blocks for the first message, read once for each run.
  def files
    @files ||= Files.new(cards.values).content
  end

  def changes_proposed
    proposed.each_with_index.map { |data, index| Change.new(self, index, data) }
  end

  def busy?
    conversation&.state == :working
  end

  # What the assistant proposes (Assistant::Tools::ProposeReorganization), in place of what it proposed before. It
  # raises Invalid, saying why, when a change names a card or a part it can't touch, leaves a file behind, or touches
  # what another change already does.
  def propose(summary, changes)
    changes = Array(changes).map { |change| normalized(change) }
    changes.each { |change| check(change, changes) }
    check_overlaps(changes)
    @cards = nil
    update!(summary: summary.to_s.strip, proposed: changes)
  end

  # Applies the changes chosen (their indexes) at once, in its user's name: every card they touch gets one version,
  # tied to it. Returns false when none is chosen or it was applied already.
  def apply(indexes)
    chosen = changes_proposed.select { |change| indexes.include?(change.index) && !change.stale? }
    return false if chosen.empty? || applied_at

    transaction do
      Current.set(user: user) do
        # A card renamed by one change and refilled by another is written once, as one version.
        results = chosen.flat_map(&:results).group_by(&:key).map { |_key, same| same.reduce(:merge) }
        kept = results.map { |result| result.parts&.map { |block, _source| block.to_version } }
        made = results.zip(kept).to_h { |result, blocks| [ result.key, write(result, blocks) ] }
        chosen.each { |change| suggest_deleting(change, made) }
        reorder(chosen.find(&:reorder?), made)
        update!(applied_at: Time.current, accepted: chosen.map(&:index))
      end
    end
    true
  end

  # Whether one undo still takes it all back: none of the cards it changed was changed or deleted since.
  def undoable?
    applied_at? && !undone_at? && versions.includes(:topic).all? { |version| !version.topic.deleted? && version.topic.versions.active.last == version }
  end

  # Takes back what it applied: every card it changed goes back to the version before, a card it made goes, the
  # notices it left go, and the list gets its order back. What the bell told the others goes too, since none of it
  # happened in the end: the edits it recorded from its first version on (a card it made takes its own along). An
  # edit of its user's own that it only brought up stays. Returns false when it can't any more.
  def undo
    return false unless undoable?

    transaction do
      Topic::Activity.where(topic_id: versions.select(:topic_id), user: user, created_at: versions.minimum(:created_at)..).delete_all
      versions.includes(:topic).to_a.each do |version|
        topic = version.topic
        if (previous = topic.versions.active.where(id: ...version.id).last)
          version.update!(undone: true)
          [ topic, topic.draft_copy ].compact.each { |copy| copy.fill(previous.title, previous.kind || copy.kind, previous.blocks) }
        else
          topic.destroy!
        end
      end
      organization.topics.where("deletion_suggestion ->> 'reorganization_id' = ?", id.to_s).update_all(deletion_suggestion: nil)
      put_in_order(order_before) if order_before
      update!(undone_at: Time.current)
    end
    true
  end

  private
    def write(result, kept)
      # A card it makes is everyone's to see, as the cards its parts come from are: it's made empty, so its first
      # version is what it gets, and undoing takes it away. It's made public once filled, so the bell says it was
      # published, as a card made in the app, not edited.
      topic = result.topic || organization.topics.create!(draft: false, published: false, creator: user)
      changed = topic.revise do
        if kept
          topic.fill(result.title || topic.title, result.kind || topic.kind, kept)
        else
          topic.update!(title: result.title || topic.title, kind: result.kind || topic.kind)
        end
      end
      topic.versions.last.update!(reorganization: self) if changed
      topic.make_public unless topic.published?
      topic
    end

    # A card a change empties says where its parts went; the one it suggests deleting says why.
    def suggest_deleting(change, made)
      into = change.filled.filter_map { |result| made[result.key]&.id }
      change.emptied.each { |topic| topic.update_columns(deletion_suggestion: { reorganization_id: id, verb: change.verb, into: into }) }
      change.doomed&.update_columns(deletion_suggestion: { reorganization_id: id, verb: "delete", why: change.why })
    end

    # The cards it names, in its order, where the ones it names stand in the list; the others it can't see, or doesn't
    # name, stay where they are. The order before is kept to undo it.
    def reorder(change, made)
      return unless change

      named = change.data["order"].filter_map { |id| (made[id] || cards[id])&.id }
      all = organization.topics.saved.ordered.ids
      self.order_before = all.dup
      slots = all.each_index.select { |index| named.include?(all[index]) }
      named = named.select { |id| all.include?(id) }
      slots.zip(named).each { |slot, id| all[slot] = id }
      put_in_order(all)
    end

    def put_in_order(ids)
      ids = ids & organization.topics.saved.ids
      ids += organization.topics.saved.where.not(id: ids).ordered.ids
      ids.each.with_index(1) { |id, position| Topic.where(id: id).update_all(position: position) }
    end

    def normalized(change)
      change = change.to_h.stringify_keys
      raise Invalid, "\"#{change["verb"]}\" isn't a change: use one of #{VERBS.join(", ")}." unless VERBS.include?(change["verb"])

      {
        "verb" => change["verb"], "what" => change["what"].to_s.strip, "why" => change["why"].to_s.strip,
        "cards" => Array(change["cards"]).map { |card| card.to_h.stringify_keys.slice("topic_id", "new_card", "title", "kind", "blocks").transform_values { |value| value.is_a?(Array) ? value.map { |block| block.to_h.stringify_keys } : value.to_s } },
        "order" => Array(change["order"]).map(&:to_s), "topic_id" => change["topic_id"].to_s.presence
      }.compact
    end

    def check(change, changes)
      case change["verb"]
      when "reorder"
        new_cards = changes.flat_map { |other| other["cards"].filter_map { |card| card["new_card"].presence } }
        unknown = change["order"] - cards.keys - new_cards
        raise Invalid, "The order names cards that aren't there: #{unknown.join(", ")}." if unknown.any?
        missing = cards.keys - change["order"]
        raise Invalid, "The order has to name every card, once each. Missing: #{missing.join(", ")}." if missing.any? || change["order"].uniq.size != change["order"].size
      when "delete"
        raise Invalid, "Give the topic_id of the card to suggest deleting." unless cards[change["topic_id"]]
      else
        raise Invalid, "A #{change["verb"]} change says how each card it touches ends up, in cards." if change["cards"].empty?
        change["cards"].each { |card| check_card(card, change) }
        check_parts(change)
      end
    end

    def check_card(card, change)
      if card["topic_id"].present?
        raise Invalid, "There's no card with topic_id \"#{card["topic_id"]}\" you can change." unless cards[card["topic_id"]]
      elsif card["new_card"].blank? || card["title"].blank? || card["blocks"].blank?
        raise Invalid, "A new card needs a new_card key, a title and its blocks."
      end
      raise Invalid, "There's no kind \"#{card["kind"]}\". The kinds: #{Kind.ordered.pluck(:name).join(", ")}." if card["kind"].present? && !Kind.exists?(name: card["kind"])
      raise Invalid, "A rename only changes titles: leave the blocks out." if change["verb"] == "rename" && card.key?("blocks")

      Array(card["blocks"]).each do |block|
        next if block["block_id"].present?
        raise Invalid, "\"#{block["type"]}\" isn't a type you can write: name a part the cards have by its block_id instead." unless Assistant::Tools::WRITABLE.include?(block["type"])

        written = Block.class_for(block["type"]).new
        written.assistant_content = block
        raise Invalid, "A #{block["type"]} block takes its content, and it was empty." if written.empty?
      end
    end

    # Every part named is one of a card this change says how it ends up, each once; and every part with files of those
    # cards goes somewhere, since files can't be written again.
    def check_parts(change)
      rewritten = change["cards"].select { |card| card["topic_id"].present? && card.key?("blocks") }.map { |card| cards[card["topic_id"]] }
      named = change["cards"].flat_map { |card| Array(card["blocks"]).filter_map { |block| block["block_id"].presence } }
      raise Invalid, "Each part can go in one card only: #{named.tally.select { |_id, count| count > 1 }.keys.join(", ")}." if named.uniq.size != named.size

      own = rewritten.flat_map(&:blocks).index_by { |block| block.id.to_s }
      stray = named - own.keys
      raise Invalid, "Blocks #{stray.join(", ")} aren't on a card this change gives its blocks: give every card a part leaves, with what stays on it." if stray.any?

      left = own.values.select { |block| block.shape.in?(%i[ files script ]) }.map { |block| block.id.to_s } - named
      raise Invalid, "Blocks #{left.join(", ")} hold files, which can't be written again: put each on a card by its block_id." if left.any?
    end

    # A card's parts change in one change at most, and so does its title.
    def check_overlaps(changes)
      %w[ blocks title ].each do |field|
        ids = changes.flat_map { |change| change["cards"].select { |card| card["topic_id"].present? && card.key?(field) }.map { |card| card["topic_id"] }.uniq }
        twice = ids.tally.select { |_id, count| count > 1 }.keys
        raise Invalid, "Cards #{twice.join(", ")} have their #{field} in more than one change: put it in one." if twice.any?
      end
    end
end
