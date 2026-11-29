require "test_helper"

class ProposalsHelperTest < ActionView::TestCase
  test "the words that differ are marked: struck before, tinted after" do
    before, after = word_changes("Juan Fabricio Perón, siete veces presidente", "Juan Domingo Perón, tres veces presidente")

    assert_equal "Juan <del>Fabricio</del> Perón, <del>siete</del> veces presidente", before
    assert_equal "Juan <ins>Domingo</ins> Perón, <ins>tres</ins> veces presidente", after
  end

  test "a part added or taken off has only one side" do
    assert_equal [ "", "<ins>Nueva tarea</ins>" ], word_changes(nil, "Nueva tarea")
  end

  test "words changed one after another are marked together" do
    assert_equal "Llamar <ins>mañana bien temprano</ins> a Pablo", word_changes("Llamar a Pablo", "Llamar mañana bien temprano a Pablo").last
  end

  test "what's written is escaped" do
    assert_equal "<ins>&lt;b&gt;</ins>", word_changes("", "<b>").last
  end
end
