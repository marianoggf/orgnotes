class Organization < ApplicationRecord
  # The logo and the cover each take one of four soft colours (the first unless one is picked), or an image.
  HUES = 4
  # The initials take white, black or one of the hues' own dark colour; none picks the one that goes with the look.
  INITIALS_COLOURS = 2 + HUES

  has_many :topics, dependent: :destroy
  has_many :conversations, class_name: "Assistant::Conversation", dependent: :destroy
  # The assistant's proposals to tidy up its cards (MAR-7), waiting or applied.
  has_many :reorganizations, dependent: :destroy
  # Shown through a lighter copy, at most the size it's drawn at on a sharp screen (decision 98).
  has_one_attached :logo do |logo|
    logo.variant :display, resize_to_limit: [ 400, 400 ], format: :webp
  end
  has_one_attached :cover do |cover|
    cover.variant :display, resize_to_limit: [ 1800, 1800 ], format: :webp
  end

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: true, format: { with: /\A[a-z0-9-]+\z/ }
  validates :logo_hue, :cover_hue, inclusion: { in: 0...HUES }
  validates :initials_colour, inclusion: { in: 0...INITIALS_COLOURS }, allow_nil: true

  before_validation :set_slug, :set_initials, on: :create

  scope :alphabetically, -> { order(Arel.sql("lower(name)")) }

  def to_param
    slug
  end

  # A draft for a new topic, `creator`'s and unpublished, like the card it makes (decision 65). One of theirs left
  # untouched from before is used again, so opening the form and leaving doesn't pile up empty drafts.
  def new_draft(creator)
    topics.where(draft: true, original: nil, title: "", creator: creator).where.missing(:blocks).first ||
      topics.create!(draft: true, published: false, creator: creator)
  end

  # The organization the way the assistant reads it: its profile, then every saved topic `user` sees, in order (their
  # own unpublished ones too, and who made the ones they can't delete), leaving out the topic `except` names.
  def to_assistant(user:, except: nil, block_ids: false)
    profile.merge(topics: topics.saved.visible_to(user).where.not(id: except).ordered.includes(:kind, :creator, blocks: { files_attachments: :blob }).map { |topic| topic.to_assistant(user, block_ids: block_ids) })
  end

  # When it last changed, for its page: its details, or the last of its published cards saved, whichever is later.
  def changed_at
    [ updated_at, topics.saved.not_deleted.where(published: true).maximum(:updated_at) ].compact.max
  end

  # Its profile, the way the assistant and the connector read it.
  def profile
    {
      organization_id: slug, name: name, initials: initials, tagline: tagline, subtitle: subtitle, badge: badge,
      industry: industry, city: city, founded: founded, employees: employees, stage: stage, website: website,
      tags: tags, cuit: cuit, legal_name: legal_name, address: address, updated: updated_at.to_date.iso8601
    }
  end

  private
    def set_slug
      self.slug = name.to_s.parameterize if slug.blank?
    end

    # A new company starts with its name's initials; blank initials, saved later, mean no letters.
    def set_initials
      self.initials = name.to_s.delete("&").split.first(2).map { |word| word[0] }.join.upcase if initials.blank?
    end
end
