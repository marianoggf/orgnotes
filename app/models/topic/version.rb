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
  has_many_attached :files

  scope :active, -> { where(undone: false) }
  scope :undone, -> { where(undone: true) }

  # Its blocks made again without saving them, to show the card as it was.
  def shown_blocks
    blocks.map { |kept| Block.from_version(kept, topic: topic) }
  end
end
