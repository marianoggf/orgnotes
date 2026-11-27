require "test_helper"

class TopicTest < ActiveSupport::TestCase
  test "plain text has the title and every block" do
    assert_equal "A qué se dedican\nEngorde de ganado en un campo de Mendoza.\nUspallata 1988, Guaymallén, El inmueble alquilado",
      topics(:about).plain_text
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

  test "a new draft for an organization reuses an untouched one" do
    assert_equal topics(:new_draft), organizations(:aldea).new_draft
    topics(:new_draft).update!(title: "Algo")
    assert_difference "Topic.count" do
      assert organizations(:aldea).new_draft.draft?
    end
  end

  test "publishing a new draft puts it last and drops what's empty" do
    draft = topics(:new_draft)
    draft.update!(title: "Vacas")
    draft.blocks.create!(type: "Block::Text", content: "Hay 120.")
    draft.blocks.create!(type: "Block::List", content: [ "" ])

    assert_equal draft, draft.publish
    assert_not draft.reload.draft?
    assert_equal 4, draft.position
    assert_equal [ "Block::Text" ], draft.blocks.map(&:type)
  end

  test "publishing an empty draft throws it away" do
    assert_nil topics(:new_draft).publish
    assert_not Topic.exists?(topics(:new_draft).id)
  end

  test "editing works on a copy that replaces the original when published" do
    original = topics(:papers)
    copy = original.edit_draft

    assert copy.draft?
    assert_equal original, copy.original
    assert_equal original.blocks.map(&:content), copy.blocks.map(&:content)
    assert_equal copy, original.edit_draft, "the copy left from before is used again"

    copy.update!(title: "Papeles al día")
    copy.blocks.first.update!(content: [ [ true, "Firmar el acta" ] ])

    assert_equal original, copy.publish
    assert_not Topic.exists?(copy.id)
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

    assert_nil copy.publish
    assert_equal [ "Con quién hablar", 1 ], [ original.reload.title, original.blocks.count ]
  end
end
