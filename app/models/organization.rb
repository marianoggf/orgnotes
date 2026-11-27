class Organization < ApplicationRecord
  # Each organization gets one of the prototype's soft colours, in the order they're added.
  HUES = 6

  has_many :topics, dependent: :destroy
  has_one_attached :logo
  has_one_attached :cover

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: true, format: { with: /\A[a-z0-9-]+\z/ }

  before_validation :set_slug, on: :create
  before_create :pick_hue

  scope :alphabetically, -> { order(Arel.sql("lower(name)")) }

  def to_param
    slug
  end

  private
    def set_slug
      self.slug = name.to_s.parameterize if slug.blank?
    end

    def pick_hue
      self.hue = Organization.count % HUES
    end
end
