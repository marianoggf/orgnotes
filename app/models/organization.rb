class Organization < ApplicationRecord
  # Each organization gets one of the prototype's soft colours, in the order they're added.
  HUES = 6

  has_many :topics, dependent: :destroy
  has_many :conversations, class_name: "Assistant::Conversation", dependent: :destroy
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

  # A draft for a new topic. One left untouched from before is used again, so opening the form and leaving
  # doesn't pile up empty drafts.
  def new_draft
    topics.where(draft: true, original: nil, title: "").where.missing(:blocks).first || topics.create!(draft: true)
  end

  # The organization the way the assistant reads it: its profile, then every saved topic, in order.
  def to_assistant
    {
      organization_id: slug, name: name, initials: initials, tagline: tagline, subtitle: subtitle, badge: badge,
      industry: industry, city: city, founded: founded, employees: employees, stage: stage, website: website,
      tags: tags, cuit: cuit, legal_name: legal_name, address: address, updated: updated_at.to_date.iso8601,
      topics: topics.saved.ordered.includes(blocks: { files_attachments: :blob }).map(&:to_assistant)
    }
  end

  private
    def set_slug
      self.slug = name.to_s.parameterize if slug.blank?
    end

    def pick_hue
      self.hue = Organization.count % HUES
    end
end
