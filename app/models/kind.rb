# What a card is about, for finding your way among many: General, Novedades, Decisiones… (decision 47). Each kind has
# its colour and its icon, the one the card's row shows in the organization's list. Every card has a kind. A new card
# starts as General, the first kind, which is the default of the cards' table.
class Kind < ApplicationRecord
  has_many :topics, dependent: :restrict_with_error

  validates :name, presence: true, length: { maximum: 15 }, uniqueness: true
  validates :color, format: { with: /\A#\h{6}\z/ }
  validates :icon, inclusion: { in: IconsHelper::ICONS.keys.map(&:to_s) }

  scope :ordered, -> { order(:id) }
end
