# What a card is about, for finding your way among many: General, Decisiones, Trámites… (decisions 47 and 72). Each
# kind has its colour, its icon, the one the card's row shows in the organization's list, and a line saying what goes
# in it, shown on hover. Every card has a kind. A new card starts as General, the first kind, which is the default of
# the cards' table.
class Kind < ApplicationRecord
  has_many :topics, dependent: :restrict_with_error

  validates :name, presence: true, length: { maximum: 20 }, uniqueness: true
  validates :description, presence: true
  validates :color, format: { with: /\A#\h{6}\z/ }
  validates :icon, inclusion: { in: IconsHelper::ICONS.keys.map(&:to_s) }

  scope :ordered, -> { order(:id) }
end
