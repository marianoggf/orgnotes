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
end
