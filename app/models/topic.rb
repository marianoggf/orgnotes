# A card on an organization: a title plus an ordered list of blocks, and its kind (General, Decisiones…).
#
# Topics are written as drafts. A new one starts as a draft; editing a saved one works on a draft copy of it
# (its `original`, the card). Drafts never show in the organization's list and the assistant only ever changes
# drafts. A draft saves itself into its card every so often while it's edited (`save_card`), and each save that
# changes the card is a version of it, to undo and redo. "Guardar y ver completo" saves it one last time (`publish`).
#
# A proposal is another draft copy of a saved card, where the assistant writes the improvements it proposes. It's
# shown beside the card and never saves itself: accepting it saves it into the card as one version, to undo from the
# card's history, and discarding it just destroys it.
#
# A new card starts unpublished, seen only by its creator, until they press "Publicar" on its page (`make_public`),
# whether it was made in the form or by the connector (the MCP server). Not to be confused with `draft` and
# `publish`, which are the form's working copy and "Guardar y ver completo" (decisions 58 and 65).
#
# A deleted card is gone for everyone, as if it had been deleted, but it stays in the database with its blocks, versions
# and conversations, for Mariano to bring back by hand (`deleted_at`, decision 86).
class Topic < ApplicationRecord
  include Positionable

  belongs_to :organization
  belongs_to :kind
  belongs_to :original, class_name: "Topic", optional: true
  # Who made it: a new draft's and its card's, and the connector's cards'. Cards from before have none (decision 65).
  belongs_to :creator, class_name: "User", optional: true
  has_one :draft_copy, -> { where(proposal: false) }, class_name: "Topic", foreign_key: :original_id, inverse_of: :original, dependent: :destroy
  has_one :proposal_copy, -> { where(proposal: true) }, class_name: "Topic", foreign_key: :original_id, inverse_of: :original, dependent: :destroy
  has_many :blocks, -> { ordered }, dependent: :destroy
  has_many :conversations, class_name: "Assistant::Conversation", dependent: :destroy
  has_many :versions, -> { order(:id) }, dependent: :destroy
  # The videos asked for of it (decision 92), on it or not.
  has_many :animations, dependent: :destroy
  # What was done to it, for the bell (decision 116).
  has_many :activities, dependent: :destroy

  scope :saved, -> { where(draft: false) }
  scope :not_deleted, -> { where(deleted_at: nil) }
  # The cards `user` sees: the published ones and their own unpublished ones, none of them deleted.
  scope :visible_to, ->(user) { not_deleted.and(where(published: true).or(where(creator: user))) }

  before_create :place_first, unless: -> { draft? || position? }

  # The draft to edit this topic in: the copy left from before, if any, or a new copy of it.
  def edit_draft
    draft_copy || transaction { copy_into(create_draft_copy!(organization: organization, title: title, kind: kind, draft: true)) }
  end

  # Asks the assistant for a proposal for this card, for `user`: a copy of the card for it to improve, and the
  # instruction to do it. Returns the instruction, to reply to, or nil when a proposal is already waiting.
  def propose(user)
    return if proposal_copy

    transaction do
      copy = copy_into(create_proposal_copy!(organization: organization, title: title, kind: kind, draft: true, proposal: true))
      copy.conversations.create!(user: user, organization: organization).ask(I18n.t("topics.proposals.instruction"))
    end
  end

  # A proposal, accepted: it's saved into its card as one version and goes. A draft of the card left from editing it
  # before is brought up to the card, on the forms open on it too, or they would show the card without the proposal,
  # and their next save would take it away again. Returns the card.
  def accept
    transaction do
      card = save_card
      card.draft_copy&.fill(card.title, card.kind, card.blocks.map(&:to_version))
      card.draft_copy&.show_editors_all
      destroy!
      card
    end
  end

  # On a proposal: whether its title, or one of its blocks, isn't on the card as the card is now.
  def proposed_title?
    title != original.title
  end

  def proposed?(block)
    @card_blocks ||= original.blocks.map(&:to_version)
    @card_blocks.exclude?(block.to_version)
  end

  # On a proposal: what it changes on the card as the card is now, in its order. The title, then each part: one the
  # card doesn't have is a change to a part of the same type the proposal took off (the first such, in order), or else
  # a new one; a part of the card the proposal doesn't keep, and no change took the place of, is removed. Each is a
  # [kind, before, after] triple: :title (the two titles), :changed (the two blocks), :added (nil and the block) or
  # :removed (the block and nil).
  def proposed_changes
    kept = blocks.map(&:to_version)
    gone = original.blocks.reject { |block| kept.include?(block.to_version) }
    changes = blocks.select { |block| proposed?(block) }.map do |block|
      replaced = gone.find { |old| old.type == block.type }
      replaced ? [ :changed, gone.delete(replaced), block ] : [ :added, nil, block ]
    end
    [ *([ [ :title, original.title, title ] ] if proposed_title?), *changes, *gone.map { |block| [ :removed, block, nil ] } ]
  end

  # Whether the assistant is working on it for someone.
  def busy?
    conversations.any? { |conversation| conversation.state == :working }
  end

  # Saves a draft into its card, and it stays a draft to go on editing. Empty lines and blocks stay out of the card.
  # The first save of a new draft makes its card, first in its organization, unpublished and the draft's creator's as
  # the draft is. A draft with nothing in it leaves the
  # card as it was. A save that changes the card keeps it as a version, after the one from before editing, and drops
  # the versions undone. Returns the card, or nil when there's none yet.
  def save_card
    kept = blocks.reject(&:empty?).map(&:to_version)
    return original if title.blank? && kept.empty?

    transaction do
      card = original || organization.topics.create!(draft: false, published: published, creator: creator).tap { |created| update!(original: created) }
      card.keep_version(user: nil) if card.versions.none? && (card.title.present? || card.blocks.any?)
      unless card.title == title && card.kind_id == kind_id && card.blocks.map(&:to_version) == kept
        card.fill(title, kind, kept)
        card.versions.undone.destroy_all
        card.keep_version
      end
      card
    end
  end

  # The card and the draft go back to the version before the card's last one, whoever made it, on every form open on
  # it (decision 129). What the draft has that isn't saved yet is saved first, so undoing it can be redone.
  def undo
    card = save_card or return
    previous, last = card.versions.active.last(2)
    return unless last

    transaction do
      last.update!(undone: true)
      go_to previous
    end
  end

  # The card and the draft go forward to the first version undone.
  def redo
    version = original&.versions&.undone&.first or return

    transaction do
      version.update!(undone: false)
      go_to version
    end
  end

  # From the card's history: the card and the draft go to `version`, one of the card's. The versions after it are
  # undone and the ones up to it aren't, so the form's undo and redo go on from there. What the draft has that isn't
  # saved yet is saved first, so going back can be redone. Returns false when the version is gone by then.
  def go_back_to(version)
    card = save_card or return false
    version = card.versions.find_by(id: version.id) or return false

    transaction do
      card.versions.where(id: ..version.id).update_all(undone: false)
      card.versions.where(id: version.id.succ..).update_all(undone: true)
      go_to version
    end
    true
  end

  # Whether `user` may see it: a draft goes by the card it edits, and a new draft by itself.
  def visible_to?(user)
    !card.deleted? && (card.published? || card.creator_id == user.id)
  end

  # Whether `user` may delete it: only whoever created the card, or anyone when it has no creator (decision 86). A draft
  # goes by the card it edits, and a new draft by itself.
  def deletable_by?(user)
    card.creator_id.nil? || card.creator_id == user.id
  end

  def deleted?
    deleted_at?
  end

  # The cards a reorganization moved its parts to, when it left it empty (MAR-7), the ones `user` sees.
  def emptied_into(user)
    ids = deletion_suggestion.to_h.fetch("into", [])
    organization.topics.saved.visible_to(user).where(id: ids).ordered
  end

  # "Eliminar tarjeta", on the card or on its form's draft: the card is gone for everyone, as if deleted, but stays
  # with its blocks, versions and conversations, the form's too, for Mariano to bring back by hand (decision 86). The
  # form's draft and a proposal waiting are working copies, not cards, so they go for good, and so does a new card's
  # draft that was never saved into a card. Deleting isn't an edit, so "Actualizada" stays.
  def soft_delete
    return destroy! if draft? && !original

    transaction do
      card.draft_copy&.conversations&.update_all(topic_id: card.id)
      card.draft_copy&.destroy!
      card.proposal_copy&.destroy!
      card.update_columns(deleted_at: Time.current)
      Topic::Activity.record(card, "deleted")
    end
  end

  # "Publicar", on an unpublished card's page: everyone sees it from now on. It isn't an edit, so "Actualizada" stays.
  def make_public
    self.published = true
    save!(touch: false)
    Topic::Activity.record(self, "published")
  end

  # Changes a card in place from outside its form (the connector's edit_card): what the block does is one version, to
  # undo in the app as a save from the form is, with the card as it was before as the first version when it had none.
  # A draft left open on it is brought to the card as it ends up, so its next save doesn't take the card back, and the
  # forms open on it show it (decision 129). Returns whether the card changed.
  def revise
    before = [ title, kind_id, blocks.map(&:to_version) ]
    transaction do
      keep_version(user: nil) if versions.none? && (title.present? || blocks.any?)
      yield
      blocks.reset
      next false if [ title, kind_id, blocks.map(&:to_version) ] == before

      touch
      versions.undone.destroy_all
      keep_version
      draft_copy&.fill(title, kind, blocks.map(&:to_version))
      draft_copy&.show_editors_all
      true
    end
  end

  # On a draft: what changed on its form, shown on every form open on it but the browser tab it came from, which shows
  # it already (decision 129). The draft is one per card, so whoever has the card open has its form on this one. Someone
  # else's unpublished card isn't opened, so nothing reaches anyone but its creator.
  def show_editors(action, **options)
    Turbo::StreamsChannel.public_send("broadcast_#{action}_to", self, :editors, attributes: { "data-tab": Current.tab }.compact, **options)
  end

  # A block just added or moved, where it is now on the form.
  def show_editors_block(block, **locals)
    options = { partial: "blocks/editor", locals: { block: block, **locals } }
    if (following = block.following)
      show_editors(:before, target: ActionView::RecordIdentifier.dom_id(following), **options)
    else
      show_editors(:append, target: "blocks", **options)
    end
  end

  # A block changed, drawn again where it is.
  def redraw_editors_block(block, **locals)
    show_editors(:replace, target: ActionView::RecordIdentifier.dom_id(block), partial: "blocks/editor", locals: { block: block, **locals })
  end

  # A block removed, or about to be put somewhere else.
  def remove_editors_block(block)
    show_editors(:remove, target: ActionView::RecordIdentifier.dom_id(block))
  end

  # The whole form drawn again, when the card and its draft went to another version or were changed from outside it.
  def show_editors_all
    show_editors(:replace, target: "topic_title", partial: "topics/title", locals: { topic: self })
    show_editors(:replace, target: "topic_kind", partial: "topics/kind", locals: { topic: self })
    show_editors(:update, target: "blocks", partial: "blocks/editor", collection: blocks, as: :block)
    show_editors(:replace, target: "card_history", partial: "topics/history", locals: { topic: self })
  end

  # Gives the topic `title`, `kind` and new blocks made from what versions keep of them (Block#to_version).
  def fill(title, kind, kept)
    update!(title: title, kind: kind, updated_at: Time.current)
    blocks.destroy_all
    kept.each.with_index(1) { |block, position| Block.rebuild(block, topic: self, position: position) }
    blocks.reset
  end

  # A version of the card as it is now, made by `user`: whoever saves it, or nobody for the card as it was before its
  # first version, who made it isn't known. Only the last Version::KEPT stay. Each file once: a card's video shares the
  # card's pictures it shows. A version someone made is an edit the others hear of, once the card is published.
  def keep_version(user: Current.user)
    versions.create!(title: title, kind: kind, blocks: blocks.map(&:to_version), files: blocks.flat_map { |block| block.files.blobs }.uniq, user: user)
    versions.reorder(id: :desc).offset(Version::KEPT).destroy_all
    Topic::Activity.record(self, "edited", user: user)
  end

  # Who made the card as it is now: its last version's author, which undo and "Volver a esta versión" move with it.
  # Nil for a card whose last version is from before versions had one.
  def editor
    versions.reject(&:undone?).last&.user
  end

  # All its text, for finding it and for the assistant.
  def plain_text
    [ title, *blocks.map(&:plain_text) ].compact_blank.join("\n")
  end

  # The card as a WhatsApp message (MAR-95): its title in bold, its parts as the CSV writes them (decision 62), so
  # pictures, videos, audios and documents stay out, and its link last, for the family to open it in the app.
  def to_whatsapp(url)
    [ ("*#{title}*" if title.present?), Organization::Export.text_of(self), url ].compact_blank.join("\n\n")
  end

  # The topic the way the assistant reads it. Read for `user`, someone else's card says who made it, since only they
  # may delete it (decision 86).
  # With `block_ids`, each block says its id, for the reorganization to name the parts it moves (MAR-7).
  def to_assistant(user = nil, block_ids: false)
    { topic_id: id, title: title, kind: kind.name, updated: updated_at.to_date.iso8601, **(published? ? {} : { unpublished: true }),
      **(user && !deletable_by?(user) ? { created_by: creator.name } : {}),
      blocks: blocks.map { |block| block_ids ? { block_id: block.id.to_s, **block.to_assistant } : block.to_assistant } }
  end

  # One line of it for the organization's list: its first text, or else its first block's lines.
  def peek
    blocks.find { |block| block.is_a?(Block::Text) }&.content || blocks.first&.peek.to_s
  end

  private
    # The card it is, or the one it edits as a draft; a new draft is its own.
    def card
      (original if draft?) || self
    end

    def siblings
      organization.topics.saved
    end

    def copy_into(copy)
      blocks.each { |block| block.copy_to(copy) }
      copy
    end

    def go_to(version)
      [ self, original ].each { |topic| topic.fill(version.title, version.kind || topic.kind, version.blocks) }
      show_editors_all
    end
end
