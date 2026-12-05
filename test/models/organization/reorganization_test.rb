require "test_helper"

class Organization::ReorganizationTest < ActiveSupport::TestCase
  setup do
    @aldea = organizations(:aldea)
    @reorganization = Organization::Reorganization.create!(organization: @aldea, user: users(:mariano))
    @about, @people, @papers = topics(:about, :people, :papers)
  end

  test "asking for one makes it with its conversation and the instruction to reply to" do
    instruction = Organization::Reorganization.start(@aldea, users(:mariano), "juntá lo repetido")

    reorganization = instruction.conversation.reorganization
    assert_equal users(:mariano), reorganization.user
    assert_equal "juntá lo repetido", instruction.text
    assert reorganization.conversation.on_reorganization?
  end

  test "with nothing asked for, it asks for the proposal" do
    instruction = Organization::Reorganization.start(@aldea, users(:mariano))

    assert_equal "Proponé cómo ordenar las tarjetas de esta empresa.", instruction.text
  end

  test "it sees the cards its user sees, and no one else's unpublished one" do
    reorganization = Organization::Reorganization.create!(organization: organizations(:bosque), user: users(:mariano))

    assert_equal [ topics(:shed), topics(:idea) ].map(&:id), reorganization.cards.values.map(&:id)
  end

  test "joining two cards moves the parts, with their files, into the one that stays and leaves the other empty, with a notice" do
    propose merge

    assert @reorganization.apply([ 0 ])

    assert_equal "Papeles y gente", @papers.reload.title
    assert_equal %w[ Block::Todo Block::Picture Block::People ], @papers.blocks.map(&:type)
    assert_equal [ blobs(:photo) ], @papers.blocks.second.files.blobs
    assert_empty @people.reload.blocks
    assert_equal "Con quién hablar", @people.title
    assert_equal({ "reorganization_id" => @reorganization.id, "verb" => "merge", "into" => [ @papers.id ] }, @people.deletion_suggestion)
    assert_not @people.deleted?
    assert_equal [ users(:mariano) ], @papers.versions.last(1).map(&:user)
    assert_equal [ @reorganization ] * 2, [ @papers, @people ].map { |topic| topic.versions.last.reorganization }
    assert @reorganization.reload.applied_at
    assert_equal [ 0 ], @reorganization.accepted
  end

  test "a new card takes parts from others, goes where the order puts it, and the rest of the list keeps its order" do
    @reorganization.propose("Una tarjeta para la gente", [
      { "verb" => "create", "what" => "«Personas»", "why" => "Falta.",
        "cards" => [ { "new_card" => "n1", "title" => "Personas", "kind" => "Personal de empresa", "blocks" => [ { "block_id" => blocks(:people_list).id.to_s }, { "type" => "text", "text" => "Los de siempre." } ] },
          { "topic_id" => @people.id.to_s, "blocks" => [] } ] },
      { "verb" => "reorder", "what" => "Primero la gente", "why" => "Se usa más.", "order" => [ "n1", @papers.id.to_s, @about.id.to_s, @people.id.to_s ] }
    ])

    assert @reorganization.apply([ 0, 1 ])

    created = @aldea.topics.saved.find_by!(title: "Personas")
    assert_equal kinds(:staff), created.kind
    assert created.published?
    assert_equal users(:mariano), created.creator
    assert_equal [ "Cristina Ferrari, Firma por la sociedad\nOmar Lucero, Empleado rural", "Los de siempre." ], created.blocks.map(&:plain_text)
    assert_equal [ created, @papers, @about, @people ], @aldea.topics.saved.ordered.to_a
    assert_equal [ @reorganization ], created.versions.map(&:reorganization)
  end

  test "the bell tells the others what it changed: an edit of each card, and a card it made as published" do
    propose merge, { "verb" => "create", "what" => "«Nueva»", "why" => "z", "cards" => [ { "new_card" => "n1", "title" => "Nueva", "blocks" => [ { "type" => "text", "text" => "Algo." } ] } ] }

    @reorganization.apply([ 0, 1 ])

    created = @aldea.topics.find_by!(title: "Nueva")
    assert_equal [ [ [ "edited", users(:mariano) ] ] ] * 2, [ @papers, @people ].map { |topic| topic.activities.map { |activity| [ activity.action, activity.user ] } }
    assert_equal [ "published" ], created.activities.map(&:action)
  end

  test "undoing it takes back what the bell told the others, and leaves an edit of its user's own it only brought up" do
    earlier = Topic::Activity.create!(topic: @papers, user: users(:mariano), action: "edited", created_at: 10.minutes.ago, updated_at: 10.minutes.ago)
    mine = Topic::Activity.create!(topic: @about, user: users(:mariano), action: "edited")
    propose merge
    @reorganization.apply([ 0 ])

    @reorganization.undo

    assert_equal [ earlier ], @papers.activities.reload
    assert_empty @people.activities.reload
    assert_equal [ mine ], @about.activities.reload, "a card it didn't touch keeps its own"
  end

  test "a card renamed in one change and refilled in another is saved once" do
    @reorganization.propose("Dos cambios", [
      { "verb" => "merge", "what" => "«Papeles» + «Con quién hablar»", "why" => "x",
        "cards" => [ { "topic_id" => @papers.id.to_s, "blocks" => [ { "block_id" => blocks(:papers_todo).id.to_s }, { "block_id" => blocks(:papers_picture).id.to_s }, { "block_id" => blocks(:people_list).id.to_s } ] },
          { "topic_id" => @people.id.to_s, "blocks" => [] } ] },
      { "verb" => "rename", "what" => "«Papeles» → «Papeles de la sociedad»", "why" => "y", "cards" => [ { "topic_id" => @papers.id.to_s, "title" => "Papeles de la sociedad" } ] }
    ])

    assert_difference -> { @papers.versions.count }, 2 do
      @reorganization.apply([ 0, 1 ])
    end
    assert_equal "Papeles de la sociedad", @papers.reload.title
    assert_equal 3, @papers.blocks.count
  end

  test "suggesting to delete a card leaves it, with a notice that says why" do
    @reorganization.propose("Una vacía", [ { "verb" => "delete", "what" => "«Papeles»", "why" => "Está repetida.", "topic_id" => @papers.id.to_s } ])

    @reorganization.apply([ 0 ])

    assert_not @papers.reload.deleted?
    assert_equal({ "reorganization_id" => @reorganization.id, "verb" => "delete", "why" => "Está repetida." }, @papers.deletion_suggestion)
  end

  test "only the changes picked are applied" do
    propose merge, rename

    @reorganization.apply([ 1 ])

    assert_equal "Lo que hacemos", @about.reload.title
    assert_equal 1, @people.reload.blocks.count
  end

  test "nothing picked, or applied already, applies nothing" do
    propose rename

    assert_not @reorganization.apply([])
    assert @reorganization.apply([ 0 ])
    assert_not @reorganization.apply([ 0 ])
  end

  test "a change whose cards changed since it was proposed isn't applied" do
    propose merge, rename
    blocks(:people_list).destroy!

    @reorganization.apply([ 0, 1 ])

    assert @reorganization.changes_proposed.first.stale?
    assert_equal "Papeles", @papers.reload.title
    assert_equal "Lo que hacemos", @about.reload.title
  end

  test "one undo takes every card back, the files too, takes away the cards it made and the notices, and puts the order back" do
    @reorganization.propose("Todo", [
      merge,
      { "verb" => "create", "what" => "«Nueva»", "why" => "z", "cards" => [ { "new_card" => "n1", "title" => "Nueva", "blocks" => [ { "type" => "text", "text" => "Algo." } ] } ] },
      { "verb" => "reorder", "what" => "Otro orden", "why" => "w", "order" => [ @people.id.to_s, @papers.id.to_s, "n1", @about.id.to_s ] }
    ])
    @reorganization.apply([ 0, 1, 2 ])
    assert @reorganization.undoable?

    assert @reorganization.undo

    assert_equal "Papeles", @papers.reload.title
    assert_equal %w[ Block::Todo Block::Picture ], @papers.blocks.map(&:type)
    assert_equal [ blobs(:photo) ], @papers.blocks.second.files.blobs
    assert_equal [ "Block::People" ], @people.reload.blocks.map(&:type)
    assert_nil @people.deletion_suggestion
    assert_nil @aldea.topics.find_by(title: "Nueva")
    assert_equal [ @about, @people, @papers ], @aldea.topics.saved.ordered.to_a
    assert @reorganization.reload.undone_at
    assert_not @reorganization.undoable?
  end

  test "once one of its cards is edited, it can't be undone at once" do
    propose merge
    @reorganization.apply([ 0 ])

    @papers.reload.revise { @papers.update!(title: "Otra cosa") }

    assert_not @reorganization.undoable?
    assert_not @reorganization.undo
  end

  test "once one of its cards is deleted, it can't be undone at once" do
    propose merge
    @reorganization.apply([ 0 ])

    @people.reload.soft_delete

    assert_not @reorganization.undoable?
  end

  test "a draft open on a card it changes follows it there and back" do
    draft = @people.edit_draft
    propose merge

    @reorganization.apply([ 0 ])
    assert_empty draft.reload.blocks

    @reorganization.undo
    assert_equal [ "Block::People" ], draft.reload.blocks.map(&:type)
  end

  test "the assistant is told when a card it names isn't one it can touch" do
    error = assert_raises(Organization::Reorganization::Invalid) do
      @reorganization.propose("x", [ { "verb" => "rename", "what" => "x", "why" => "y", "cards" => [ { "topic_id" => topics(:shed).id.to_s, "title" => "Otro" } ] } ])
    end

    assert_match "There's no card with topic_id \"#{topics(:shed).id}\"", error.message
  end

  test "the assistant is told when a part with files would be left behind" do
    error = assert_raises(Organization::Reorganization::Invalid) do
      @reorganization.propose("x", [ { "verb" => "split", "what" => "x", "why" => "y",
        "cards" => [ { "topic_id" => @papers.id.to_s, "blocks" => [ { "block_id" => blocks(:papers_todo).id.to_s } ] } ] } ])
    end

    assert_match "Blocks #{blocks(:papers_picture).id} hold files", error.message
  end

  test "the assistant is told when a part comes from a card the change doesn't give the blocks of" do
    error = assert_raises(Organization::Reorganization::Invalid) do
      @reorganization.propose("x", [ { "verb" => "merge", "what" => "x", "why" => "y",
        "cards" => [ { "topic_id" => @about.id.to_s, "blocks" => [ { "block_id" => blocks(:about_text).id.to_s }, { "block_id" => blocks(:about_places).id.to_s }, { "block_id" => blocks(:people_list).id.to_s } ] } ] } ])
    end

    assert_match "Blocks #{blocks(:people_list).id} aren't on a card this change gives its blocks", error.message
  end

  test "the assistant is told when two changes give the same card its blocks" do
    error = assert_raises(Organization::Reorganization::Invalid) do
      @reorganization.propose("x", [ merge, merge ])
    end

    assert_match "have their blocks in more than one change", error.message
  end

  test "the assistant is told when an order leaves a card out" do
    error = assert_raises(Organization::Reorganization::Invalid) do
      @reorganization.propose("x", [ { "verb" => "reorder", "what" => "x", "why" => "y", "order" => [ @about.id.to_s ] } ])
    end

    assert_match "Missing: #{@people.id}, #{@papers.id}", error.message
  end

  test "the assistant is told when a new card has nothing in it" do
    error = assert_raises(Organization::Reorganization::Invalid) do
      @reorganization.propose("x", [ { "verb" => "create", "what" => "x", "why" => "y", "cards" => [ { "new_card" => "n1", "title" => "Nueva" } ] } ])
    end

    assert_match "A new card needs", error.message
  end

  private
    def propose(*changes)
      @reorganization.propose("Lo que encontré", changes)
    end

    def merge
      { "verb" => "merge", "what" => "«Papeles» + «Con quién hablar»", "why" => "Hablan de lo mismo.",
        "cards" => [ { "topic_id" => @papers.id.to_s, "title" => "Papeles y gente",
          "blocks" => [ { "block_id" => blocks(:papers_todo).id.to_s }, { "block_id" => blocks(:papers_picture).id.to_s }, { "block_id" => blocks(:people_list).id.to_s } ] },
          { "topic_id" => @people.id.to_s, "blocks" => [] } ] }
    end

    def rename
      { "verb" => "rename", "what" => "«A qué se dedican» → «Lo que hacemos»", "why" => "Más corto.", "cards" => [ { "topic_id" => @about.id.to_s, "title" => "Lo que hacemos" } ] }
    end

    def blobs(name)
      active_storage_blobs(name)
    end
end
