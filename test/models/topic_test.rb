require "test_helper"
require "turbo/broadcastable/test_helper"

class TopicTest < ActiveSupport::TestCase
  include Turbo::Broadcastable::TestHelper

  test "the assistant reads its kind" do
    topics(:about).update!(kind: kinds(:staff))

    assert_equal "Personal de empresa", topics(:about).to_assistant[:kind]
  end

  test "plain text has the title and every block" do
    assert_equal "A qué se dedican\nEngorde de ganado en un campo de Mendoza.\nUspallata 1988, Guaymallén, El inmueble alquilado",
      topics(:about).plain_text
  end

  test "as a WhatsApp message it's its title in bold, its parts as text, pictures left out, and its link last" do
    assert_equal "*Papeles*\n\n☐ Firmar el acta\n☑ Pedir la copia\n\nhttps://example.com/topics/1",
      topics(:papers).to_whatsapp("https://example.com/topics/1")
    assert_equal "https://example.com/topics/2", topics(:new_draft).to_whatsapp("https://example.com/topics/2")
  end

  test "peek is its first text, or else its first block's lines" do
    assert_equal "Engorde de ganado en un campo de Mendoza.", topics(:about).peek
    assert_equal "Cristina Ferrari, Firma por la sociedad · Omar Lucero, Empleado rural", topics(:people).peek
    assert_equal "", topics(:new_draft).peek
  end

  test "moving one renumbers the others and isn't an edit" do
    about = topics(:about)

    assert_no_changes -> { about.reload.updated_at } do
      topics(:papers).move_to(1)
    end
    assert_equal [ topics(:papers), topics(:about), topics(:people) ], organizations(:aldea).topics.saved.ordered.to_a
    assert_equal [ 1, 2, 3 ], organizations(:aldea).topics.saved.ordered.pluck(:position)
  end

  test "moving past the end puts it last" do
    topics(:about).move_to(99)

    assert_equal [ topics(:people), topics(:papers), topics(:about) ], organizations(:aldea).topics.saved.ordered.to_a
  end

  test "a new draft for an organization reuses its creator's untouched one" do
    assert_equal topics(:new_draft), organizations(:aldea).new_draft(users(:mariano))
    topics(:new_draft).update!(title: "Algo")
    assert_difference "Topic.count" do
      assert organizations(:aldea).new_draft(users(:mariano)).draft?
    end
  end

  test "a new draft is its creator's and unpublished, and nobody else's untouched one is reused" do
    draft = assert_difference("Topic.count") { organizations(:aldea).new_draft(users(:ana)) }

    assert_not_equal topics(:new_draft), draft
    assert_equal [ true, false, users(:ana) ], [ draft.draft?, draft.published?, draft.creator ]
  end

  test "saving a new draft makes its card, first, without what's empty, and the draft stays to go on editing" do
    draft = topics(:new_draft)
    draft.update!(title: "Vacas")
    draft.blocks.create!(type: "Block::Text", content: "Hay 120.")
    draft.blocks.create!(type: "Block::List", content: [ "", "Comprar" ])
    draft.blocks.create!(type: "Block::List", content: [ "" ])

    card = draft.save_card

    assert_equal card, draft.reload.original
    assert draft.draft?
    assert_equal 3, draft.blocks.count, "the draft keeps its empty block while it's edited"
    assert_equal [ "Vacas", 1, false ], [ card.title, card.position, card.draft ]
    assert_equal [ card, topics(:about), topics(:people), topics(:papers) ], organizations(:aldea).topics.saved.ordered.to_a, "the others move down one, and they aren't edited"
    assert_equal topics(:about).updated_at, topics(:about).reload.updated_at
    assert_equal [ false, users(:mariano) ], [ card.published?, card.creator ], "a new card starts unpublished, its creator's"
    assert_not card.visible_to?(users(:ana))
    assert_equal [ "Hay 120.", [ "Comprar" ] ], card.blocks.map(&:content)
    assert_equal 1, card.versions.count
  end

  test "saving an unchanged draft keeps no new version, and a draft with nothing in it makes no card" do
    assert_nil topics(:new_draft).save_card
    assert_no_difference "Topic.count" do
      topics(:new_draft).save_card
    end

    draft = topics(:about).edit_draft
    draft.save_card
    assert_no_difference "Topic::Version.count" do
      draft.save_card
    end
  end

  test "the first save of a card keeps it as it was before editing, then as it is" do
    draft = topics(:papers).edit_draft
    draft.update!(title: "Papeles al día")

    draft.save_card

    assert_equal [ "Papeles", "Papeles al día" ], topics(:papers).versions.map(&:title)
    assert_equal "Papeles al día", topics(:papers).reload.title
  end

  test "a card keeps its last 20 versions" do
    draft = topics(:about).edit_draft
    22.times { |count| draft.update!(title: "Vez #{count}") && draft.save_card }

    assert_equal 20, topics(:about).versions.count
    assert_equal "Vez 21", topics(:about).versions.last.title
  end

  test "each version is whoever saved it, the card as it was before its first one nobody's, and undo moves its editor" do
    draft = topics(:papers).edit_draft
    Current.set(user: users(:ana)) { draft.update!(title: "Uno") && draft.save_card }
    Current.set(user: users(:mariano)) { draft.update!(title: "Dos") && draft.save_card }

    assert_equal [ nil, users(:ana), users(:mariano) ], topics(:papers).versions.map(&:user)
    assert_equal users(:mariano), topics(:papers).editor

    Current.set(user: users(:mariano)) { draft.undo }

    assert_equal users(:ana), topics(:papers).reload.editor, "undo makes no version of its own: the card is Ana's again"
    assert_nil topics(:about).editor, "a card from before versions had an author has no editor"
  end

  test "undo takes the card and the draft back a version, saving what wasn't saved first, and redo comes back" do
    draft = topics(:papers).edit_draft
    draft.update!(title: "Uno")
    draft.save_card
    draft.update!(title: "Dos")

    draft.undo

    assert_equal [ "Uno", "Uno" ], [ draft.reload.title, topics(:papers).reload.title ]
    assert_equal [ "Papeles", "Uno" ], topics(:papers).versions.active.map(&:title)

    draft.redo

    assert_equal [ "Dos", "Dos" ], [ draft.reload.title, topics(:papers).reload.title ]
    assert topics(:papers).versions.undone.none?
  end

  test "its kind is saved into the card like the rest, and undo takes it back" do
    draft = topics(:papers).edit_draft
    assert_equal kinds(:general), draft.kind, "the copy starts with the card's kind"

    draft.update!(kind: kinds(:decisions))
    draft.save_card

    assert_equal kinds(:decisions), topics(:papers).reload.kind
    assert_equal [ kinds(:general), kinds(:decisions) ], topics(:papers).versions.map(&:kind)

    draft.undo

    assert_equal [ kinds(:general), kinds(:general) ], [ draft.reload.kind, topics(:papers).reload.kind ]
  end

  test "going back to a version kept without a kind leaves the kind as it is" do
    draft = topics(:papers).edit_draft
    draft.update!(title: "Uno", kind: kinds(:staff))
    draft.save_card
    topics(:papers).versions.update_all(kind_id: nil)

    draft.undo

    assert_equal [ "Papeles", kinds(:staff) ], [ draft.reload.title, draft.kind ]
  end

  test "undoing brings back a picture removed since, and a new save drops what was undone" do
    draft = topics(:papers).edit_draft
    draft.blocks.find_by(type: "Block::Picture").destroy!
    draft.save_card

    draft.undo

    picture = draft.reload.blocks.find_by(type: "Block::Picture")
    assert picture.files.attached?
    assert topics(:papers).reload.blocks.find_by(type: "Block::Picture").files.attached?

    draft.update!(title: "Otra cosa")
    draft.save_card
    assert topics(:papers).versions.undone.none?
    assert_nil draft.redo
  end

  test "going back to a version from the card's history undoes the ones after it, and going forward redoes them" do
    draft = topics(:papers).edit_draft
    %w[ Uno Dos Tres ].each { |title| draft.update!(title: title) && draft.save_card }
    first, uno = topics(:papers).versions.first(2)

    assert draft.go_back_to(first)

    assert_equal [ "Papeles", "Papeles" ], [ draft.reload.title, topics(:papers).reload.title ]
    assert_equal [ "Papeles" ], topics(:papers).versions.active.map(&:title)

    assert draft.go_back_to(uno)

    assert_equal "Uno", topics(:papers).reload.title
    assert_equal [ "Dos", "Tres" ], topics(:papers).versions.undone.map(&:title)
    draft.redo
    assert_equal "Dos", topics(:papers).reload.title
  end

  test "going back saves what the draft hasn't saved yet, so it can be redone" do
    draft = topics(:papers).edit_draft
    draft.update!(title: "Uno")
    draft.save_card
    draft.update!(title: "Sin guardar")

    draft.go_back_to(topics(:papers).versions.first)

    assert_equal [ "Uno", "Sin guardar" ], topics(:papers).versions.undone.map(&:title)
  end

  test "a version shows its blocks as they were, with their files, without saving them" do
    draft = topics(:papers).edit_draft
    draft.blocks.find_by(type: "Block::Picture").destroy!
    draft.save_card

    blocks = topics(:papers).versions.first.shown_blocks

    assert blocks.none?(&:persisted?)
    assert blocks.find { |block| block.is_a?(Block::Picture) }.files_with_labels.any?
    assert_no_difference -> { Block.count } do
      topics(:papers).versions.last.shown_blocks
    end
  end

  test "there's nothing to undo before the first change" do
    draft = topics(:papers).edit_draft

    assert_nil draft.undo
    assert_equal "Papeles", topics(:papers).reload.title
  end

  test "saving a new draft makes its card, and the draft stays for the form" do
    draft = topics(:new_draft)
    draft.update!(title: "Vacas")

    card = draft.save_card

    assert_equal [ "Vacas", false ], [ card.title, card.draft ]
    assert_equal card, draft.reload.original
  end

  test "saving an empty new draft makes no card" do
    assert_no_difference "Topic.count" do
      assert_nil topics(:new_draft).save_card
    end
  end

  test "editing works on a copy that is saved into the original" do
    original = topics(:papers)
    copy = original.edit_draft

    assert copy.draft?
    assert_equal original, copy.original
    assert_equal original.blocks.map(&:content), copy.blocks.map(&:content)
    assert_equal copy, original.edit_draft, "the copy left from before is used again"

    copy.update!(title: "Papeles al día")
    copy.blocks.first.update!(content: [ [ true, "Firmar el acta" ] ])

    assert_equal original, copy.save_card
    original.reload
    assert_equal [ "Papeles al día", 3, false ], [ original.title, original.position, original.draft ]
    assert_equal [ [ true, "Firmar el acta" ] ], original.blocks.first.content
    assert_equal 2, original.blocks.count
    assert original.blocks.second.files.attached?, "the picture keeps its file"
  end

  test "a copy emptied out leaves the original as it was" do
    original = topics(:people)
    copy = original.edit_draft
    copy.update!(title: "")
    copy.blocks.destroy_all

    assert_equal original, copy.save_card
    assert_equal [ "Con quién hablar", 1 ], [ original.reload.title, original.blocks.count ]
  end

  test "a proposal is a copy of the card for the assistant, with the instruction to improve it, and there's one at a time" do
    card = topics(:about)

    instruction = card.propose(users(:mariano))

    proposal = card.reload.proposal_copy
    assert proposal.draft?
    assert proposal.proposal?
    assert_equal [ card.title, card.blocks.map(&:to_version) ], [ proposal.title, proposal.blocks.map(&:to_version) ]
    assert_equal proposal, instruction.conversation.topic
    assert_equal "Proponé mejoras generales para esta tarjeta.", instruction.text
    assert_nil card.propose(users(:mariano))
    assert_not_includes organizations(:aldea).topics.saved, proposal
  end

  test "editing a card while a proposal waits works on a draft of its own, and the card going takes both" do
    card = topics(:about)
    card.propose(users(:mariano))

    draft = card.edit_draft

    assert_not draft.proposal?
    assert_not_equal card.proposal_copy, draft
    assert_difference "Topic.count", -3 do
      card.destroy!
    end
  end

  test "accepting a proposal saves it into the card as one version, to undo, and the proposal goes" do
    card = topics(:about)
    card.propose(users(:mariano))
    proposal = card.proposal_copy
    proposal.update!(title: "Engorde en Mendoza")
    proposal.blocks.first.update!(content: "Engordan ganado en un campo de Mendoza.")

    assert_equal card, proposal.accept

    assert_equal "Engorde en Mendoza", card.reload.title
    assert_equal "Engordan ganado en un campo de Mendoza.", card.blocks.first.content
    assert_equal [ "A qué se dedican", "Engorde en Mendoza" ], card.versions.map(&:title)
    assert_not Topic.exists?(proposal.id)
    assert_nil card.reload.proposal_copy
  end

  test "accepting a proposal brings a draft left from editing the card up to it, so the form shows it" do
    card = topics(:about)
    draft = card.edit_draft
    card.propose(users(:mariano))
    proposal = card.reload.proposal_copy
    proposal.update!(title: "Engorde en Mendoza")
    proposal.blocks.first.update!(content: "Engordan ganado en un campo de Mendoza.")

    proposal.accept

    assert_equal draft, card.reload.edit_draft
    assert_equal [ "Engorde en Mendoza", "Engordan ganado en un campo de Mendoza." ], [ draft.reload.title, draft.blocks.first.content ]
    assert_no_difference "card.versions.count" do
      draft.save_card
    end
  end

  test "a proposal tells what isn't on the card as it is" do
    card = topics(:about)
    card.propose(users(:mariano))
    proposal = card.proposal_copy
    text, places = proposal.blocks

    assert_not proposal.proposed_title?
    assert_not proposal.proposed?(text)

    proposal.update!(title: "Engorde")
    text.update!(content: "Otro texto")
    assert proposal.proposed_title?
    assert proposal.reload.proposed?(text)
    assert_not proposal.proposed?(places)
  end

  test "a topic is busy while the assistant works on it" do
    instruction = topics(:about).propose(users(:mariano))
    proposal = topics(:about).proposal_copy

    assert proposal.busy?

    instruction.conversation.messages.create!(role: "assistant", text: "Listo.", content: [ { type: "text", text: "Listo." } ])
    assert_not proposal.reload.busy?
  end

  test "a proposal lists what it changes: the title, then parts changed, new and taken off" do
    card = topics(:about)
    card.propose(users(:mariano))
    proposal = card.proposal_copy
    text, places = proposal.blocks
    assert_empty proposal.proposed_changes

    proposal.update!(title: "Engorde")
    text.update!(content: "Engordan ganado.")
    places.destroy!
    todo = proposal.blocks.create!(type: "Block::Todo", content: [ [ false, "Comprar terneros" ] ])

    changes = proposal.reload.proposed_changes
    assert_equal [ :title, "A qué se dedican", "Engorde" ], changes.first
    assert_equal [ [ :changed, "text", "text" ], [ :added, nil, "todo" ], [ :removed, "place", nil ] ],
      changes.drop(1).map { |kind, before, after| [ kind, before&.type_key, after&.type_key ] }
    assert_equal [ "Engorde de ganado en un campo de Mendoza.", "Engordan ganado." ], changes.second.drop(1).map(&:content)
    assert_equal todo, changes.third.last
  end

  test "a card from the connector is seen only by its creator until it's made public, which isn't an edit" do
    idea = topics(:idea)

    assert_includes Topic.visible_to(users(:mariano)), idea
    assert_not_includes Topic.visible_to(users(:ana)), idea
    assert idea.visible_to?(users(:mariano))
    assert_not idea.visible_to?(users(:ana))
    assert topics(:shed).visible_to?(users(:ana))

    assert_no_changes -> { idea.reload.updated_at } do
      idea.make_public
    end
    assert idea.published?
    assert idea.visible_to?(users(:ana))
  end

  test "a draft is seen by whoever sees the card it edits, and a new one only by its creator" do
    draft = topics(:idea).edit_draft

    assert draft.visible_to?(users(:mariano))
    assert_not draft.visible_to?(users(:ana))
    assert topics(:new_draft).visible_to?(users(:mariano))
    assert_not topics(:new_draft).visible_to?(users(:ana)), "a new draft goes by itself"
    assert topics(:about).edit_draft.visible_to?(users(:ana))
  end

  test "the assistant reads that a card is unpublished, and its organization only with the cards the user sees" do
    assert topics(:idea).to_assistant[:unpublished]
    assert_not topics(:shed).to_assistant.key?(:unpublished)

    assert_equal [ "El galpón", "Una idea suelta" ], organizations(:bosque).to_assistant(user: users(:mariano))[:topics].pluck(:title)
    assert_equal [ "El galpón", "La idea de Ana" ], organizations(:bosque).to_assistant(user: users(:ana))[:topics].pluck(:title)
  end

  test "only whoever created a card deletes it, or anyone when it has no creator, and a draft goes by its card" do
    topics(:shed).update!(creator: users(:ana))

    assert topics(:about).deletable_by?(users(:ana)), "a card from before has no creator"
    assert topics(:shed).deletable_by?(users(:ana))
    assert_not topics(:shed).deletable_by?(users(:mariano))
    assert_not topics(:shed).edit_draft.deletable_by?(users(:mariano))
    assert topics(:new_draft).deletable_by?(users(:mariano))
  end

  test "a deleted card stays, with its blocks, versions and conversations, but nobody sees it, its creator neither" do
    card = topics(:idea)
    card.keep_version
    card.conversations.create!(user: users(:mariano), organization: card.organization)
    card.propose(users(:mariano))
    updated_at = card.updated_at

    assert_difference -> { Topic.count } => -1, -> { Topic::Version.count } => 0 do
      card.soft_delete
    end

    card.reload
    assert card.deleted?
    assert_equal updated_at, card.updated_at, "deleting isn't an edit"
    assert_nil card.proposal_copy, "a proposal is a working copy, and goes for good"
    assert_equal [ 1, 1, 1 ], [ card.blocks.count, card.versions.count, card.conversations.count ]
    assert_not card.visible_to?(users(:mariano))
    assert_not Topic.visible_to(users(:mariano)).include?(card)
    assert_not_includes organizations(:bosque).to_assistant(user: users(:mariano))[:topics].pluck(:title), "Una idea suelta"
  end

  test "deleting from the form deletes its card and drops the draft, its conversations going to the card" do
    draft = topics(:papers).edit_draft
    conversation = draft.conversations.create!(user: users(:mariano), organization: draft.organization)

    draft.soft_delete

    assert topics(:papers).reload.deleted?
    assert_not Topic.exists?(draft.id)
    assert_equal topics(:papers), conversation.reload.topic
  end

  test "a new card's draft never saved into a card just goes" do
    assert_difference "Topic.count", -1 do
      topics(:new_draft).soft_delete
    end
  end

  test "the assistant reads who made a card the user can't delete, and nothing of it for one they can" do
    topics(:shed).update!(creator: users(:ana))

    assert_equal "#{users(:ana).name}", topics(:shed).to_assistant(users(:mariano))[:created_by]
    assert_not topics(:shed).to_assistant(users(:ana)).key?(:created_by)
    assert_not topics(:about).to_assistant(users(:mariano)).key?(:created_by)
    assert_not topics(:shed).to_assistant.key?(:created_by)
  end

  test "revising a card in place keeps it as it was and as it is, drops what was undone, and brings a draft left open to it" do
    card = topics(:people)
    draft = card.edit_draft

    assert card.revise { card.update!(title: "Con quién") }
    assert_equal [ "Con quién hablar", "Con quién" ], card.versions.map(&:title)
    assert_equal "Con quién", draft.reload.title
    assert_equal 2, draft.blocks.first.content.size

    draft.undo
    assert card.reload.versions.undone.any?
    assert card.revise { card.blocks.first.destroy! }
    assert card.versions.undone.none?
    assert_equal [ "Con quién hablar", "Con quién hablar" ], card.versions.reload.map(&:title)
    assert_empty draft.reload.blocks
  end

  test "a card revised from outside its form, by the connector, is drawn again on every form open on it" do
    card = topics(:people)
    draft = card.edit_draft

    streams = capture_turbo_stream_broadcasts([ draft, :editors ]) { card.revise { card.update!(title: "Con quién") } }

    assert_equal %w[ topic_title topic_kind blocks card_history ], streams.map { |stream| stream["target"] }
    assert_equal "Con quién", streams.first.at_css("template input.card-name")["value"]
    assert streams.none? { |stream| stream["data-tab"] }, "every tab shows it"
  end

  test "a proposal accepted is drawn on every form open on the card" do
    card = topics(:about)
    draft = card.edit_draft
    card.propose(users(:mariano))
    card.reload.proposal_copy.update!(title: "Engorde en Mendoza")

    streams = capture_turbo_stream_broadcasts([ draft, :editors ]) { card.proposal_copy.accept }

    assert_equal "Engorde en Mendoza", streams.first.at_css("template input.card-name")["value"]
  end

  test "who saves is who made the version, whoever else wrote in the draft" do
    draft = topics(:papers).edit_draft
    Current.set(user: users(:ana)) { draft.update!(title: "Papeles al día") }

    Current.set(user: users(:mariano)) { draft.save_card }

    assert_equal users(:mariano), topics(:papers).versions.last.user
  end

  test "a revision that changes nothing keeps no version after the first" do
    card = topics(:people)

    assert_not card.revise { card.update!(title: "Con quién hablar") }
    assert_equal 1, card.versions.count
  end
end
