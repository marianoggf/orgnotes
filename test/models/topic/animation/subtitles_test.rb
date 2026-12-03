require "test_helper"

class Topic::Animation::SubtitlesTest < ActiveSupport::TestCase
  test "a short sentence is one piece, on for its whole scene" do
    lines = Topic::Animation::Subtitles.new("scenes" => [ { "says" => "Gracias por ver este video.", "start" => 0.0, "length" => 3.0 } ]).lines

    assert_equal [ Topic::Animation::Subtitles::Line.new(text: "Gracias por ver este video.", from: 0.0, to: 3.0) ], lines
  end

  test "a long sentence is cut at its words into pieces of two lines at most, after a pause when it can" do
    pieces = Topic::Animation::Subtitles.pieces("A cambio se piensan tres cosas: un kiosko en Luján, un auto a nombre de Carina, " \
      "o una casa prefabricada, que sólo está mencionada.")

    assert_equal [ "A cambio se piensan tres cosas: un kiosko en Luján,", "un auto a nombre de Carina, o una casa prefabricada,",
      "que sólo está mencionada." ], pieces
    assert pieces.all? { |piece| piece.size <= Topic::Animation::Subtitles::PIECE }
  end

  test "a sentence with no pauses is cut where a piece is full" do
    pieces = Topic::Animation::Subtitles.pieces(([ "palabra" ] * 30).join(" "))

    assert_equal 4, pieces.size
    assert pieces.all? { |piece| piece.size <= Topic::Animation::Subtitles::PIECE }
    assert_equal ([ "palabra" ] * 30).join(" "), pieces.join(" ")
  end

  test "the pieces share the time the voice speaks by how long each is, and cover the whole scene" do
    says = "#{"a" * 40}, #{"b" * 40}."
    lines = Topic::Animation::Subtitles.new("scenes" => [
      { "says" => "Hola.", "start" => 0.0, "length" => 2.0 },
      { "says" => says, "start" => 2.0, "length" => 5.3 }
    ]).lines

    assert_equal [ "Hola.", "#{"a" * 40},", "#{"b" * 40}." ], lines.map(&:text)
    # The voice speaks from 2.4 to 6.4, and the two pieces are as long: the first ends halfway.
    assert_equal [ [ 0.0, 2.0 ], [ 2.0, 4.4 ], [ 4.4, 7.3 ] ], lines.map { |line| [ line.from, line.to ] }
  end
end
