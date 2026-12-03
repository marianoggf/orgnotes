# Keeps records in the order the user put them, as positions 1, 2, 3… among their siblings.
# Used by topics within an organization and blocks within a topic. Moving one renumbers the
# siblings directly, so reordering doesn't count as an edit (updated_at stays as it was).
module Positionable
  extend ActiveSupport::Concern

  included do
    scope :ordered, -> { order(:position, :id) }
  end

  def move_to(position)
    ids = siblings.where.not(id: id).ordered.ids
    ids.insert((position.to_i - 1).clamp(0, ids.size), id)
    transaction do
      ids.each.with_index(1) { |sibling_id, index| self.class.base_class.where(id: sibling_id).update_all(position: index) }
    end
    self.position = ids.index(id) + 1
  end

  private
    def place_last
      self.position = siblings.where.not(id: id).maximum(:position).to_i + 1
    end

    def place_first
      siblings.where.not(id: id).update_all("position = position + 1")
      self.position = 1
    end
end
