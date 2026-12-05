# The card as it was saved once: its title, its kind and what it kept of its blocks (Block#to_version). A card keeps its last
# KEPT, to undo and redo. Undoing marks the version left behind as undone, and the next save drops the undone ones.
# A version holds on to the files its blocks name, so going back to it brings them back.
class Topic::Version < ApplicationRecord
  KEPT = 20

  belongs_to :topic
  # Versions kept before cards had kinds have none: going back to one leaves the kind as it is.
  belongs_to :kind, optional: true
  # Who saved it, the assistant's and the connector's versions in the name of whoever asked. Versions from before have
  # none, and a user who leaves leaves theirs without one.
  belongs_to :user, optional: true
  # The reorganization that saved it (MAR-7), which undoes it with the other cards it changed.
  belongs_to :reorganization, class_name: "Organization::Reorganization", optional: true
  has_many_attached :files

  scope :active, -> { where(undone: false) }
  scope :undone, -> { where(undone: true) }

  # What it changed from `previous`, the version before it, for the history to tell versions apart: [:title], [:kind],
  # [:order], and [:added, :changed or :removed, the block's type key] for each part. A part kept as it was, wherever
  # it moved, isn't a change; a part of a type left after those is changed while the other version has one of its type
  # left too, and added or removed when it doesn't.
  def changes_since(previous)
    changes = []
    changes << [ :title ] if title != previous.title
    changes << [ :kind ] if kind_id != previous.kind_id

    before, after = previous.blocks.dup, []
    blocks.each { |block| (index = before.index(block)) ? before.delete_at(index) : after << block }
    after.each do |block|
      index = before.index { |old| old["type"] == block["type"] }
      changes << [ index ? :changed : :added, type_key(block) ]
      before.delete_at(index) if index
    end
    changes += before.map { |block| [ :removed, type_key(block) ] }
    changes << [ :order ] if changes.none? { |change| change.size == 2 } && blocks != previous.blocks
    changes
  end

  # Its blocks made again without saving them, to show the card as it was.
  def shown_blocks
    blocks.map { |kept| Block.from_version(kept, topic: topic) }
  end

  private
    def type_key(block)
      block["type"].demodulize.underscore
    end
end
