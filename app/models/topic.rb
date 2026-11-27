# A card on an organization: a title plus an ordered list of blocks.
#
# Topics are written as drafts. A new one starts as a draft; editing a saved one works on a draft copy of it
# (its `original`). Drafts never show in the organization's list, the assistant only ever changes drafts, and
# only the user saves one (`publish`, the form's "Guardar tarjeta").
class Topic < ApplicationRecord
  include Positionable

  belongs_to :organization
  belongs_to :original, class_name: "Topic", optional: true
  has_one :draft_copy, class_name: "Topic", foreign_key: :original_id, inverse_of: :original, dependent: :destroy
  has_many :blocks, -> { ordered }, dependent: :destroy
  has_many :conversations, class_name: "Assistant::Conversation", dependent: :destroy

  scope :saved, -> { where(draft: false) }

  # The draft to edit this topic in: the copy left from before, if any, or a new copy of it.
  def edit_draft
    draft_copy || transaction do
      create_draft_copy!(organization: organization, title: title, draft: true).tap do |copy|
        blocks.each { |block| block.copy_to(copy) }
      end
    end
  end

  # Saves a draft. Empty lines and blocks are dropped first. A copy takes its original's place: the original gets
  # its title and blocks, and the copy goes. A new one goes last in its organization. A draft left with nothing
  # in it is thrown away (and an original stays as it was). Returns the saved topic, or nil when it was thrown
  # away.
  def publish
    transaction do
      blocks.each(&:tidy)
      blocks.select(&:empty?).each(&:destroy)
      blocks.reset

      if title.blank? && blocks.none?
        destroy!
        nil
      elsif original
        replace_original
      else
        place_last
        update!(draft: false)
        self
      end
    end
  end

  # All its text, for finding it and for the assistant.
  def plain_text
    [ title, *blocks.map(&:plain_text) ].compact_blank.join("\n")
  end

  # The topic the way the assistant reads it.
  def to_assistant
    { topic_id: id, title: title, updated: updated_at.to_date.iso8601, blocks: blocks.map(&:to_assistant) }
  end

  # The draft as it is, kept with an instruction to the assistant so Descartar can put it back (`restore`).
  def snapshot
    { "title" => title, "blocks" => blocks.map { |block| block.slice("id", "type", "position", "content") } }
  end

  # Puts the draft back as `snapshot` had it: its title, and its blocks with their content and order. Blocks added
  # since go. A picture, video or document block removed since can't come back, since its files went with it.
  def restore(snapshot)
    transaction do
      reload.update!(title: snapshot["title"])
      blocks.where.not(id: snapshot["blocks"].pluck("id")).destroy_all
      snapshot["blocks"].each do |saved|
        block = blocks.find_by(id: saved["id"]) || saved["type"].constantize.new(id: saved["id"], topic: self)
        next if block.new_record? && block.shape == :files

        block.update!(position: saved["position"], content: saved["content"])
      end
      blocks.reset
    end
  end

  # One line of it for the organization's list: its first text, or else its first block's lines.
  def peek
    blocks.find { |block| block.is_a?(Block::Text) }&.content || blocks.first&.peek.to_s
  end

  private
    def siblings
      organization.topics.saved
    end

    def replace_original
      original.blocks.destroy_all
      blocks.update_all(topic_id: original.id)
      original.update!(title: title, updated_at: Time.current)
      conversations.update_all(topic_id: original.id)
      blocks.reset
      destroy!
      original.reload
    end
end
