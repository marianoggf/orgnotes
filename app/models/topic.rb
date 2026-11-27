# A card on an organization: a title plus an ordered list of blocks.
class Topic < ApplicationRecord
  include Positionable

  belongs_to :organization
  has_many :blocks, -> { ordered }, dependent: :destroy

  scope :saved, -> { where(draft: false) }

  # All its text, for finding it and for the assistant.
  def plain_text
    [ title, *blocks.map(&:plain_text) ].compact_blank.join("\n")
  end

  # One line of it for the organization's list: its first text, or else its first block's lines.
  def peek
    blocks.find { |block| block.is_a?(Block::Text) }&.content || blocks.first&.peek.to_s
  end

  private
    def siblings
      organization.topics.saved
    end
end
