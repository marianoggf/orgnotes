require "test_helper"

class IntroVideo::SceneTest < ActiveSupport::TestCase
  setup do
    @scene = IntroVideo::Scene.new(key: "cards", title: "Las tarjetas", says: "Una tarjeta. ¿Otra tarjeta? Sí.", start: 10.0, length: 6.0,
      words: [ [ "una", 10.5, 10.8 ], [ "tarjeta", 10.9, 11.6 ], [ "otra", 12.0, 12.4 ], [ "tarjeta", 12.5, 13.2 ], [ "sí", 14.0, 14.3 ] ])
  end

  test "a move starts at a word the scene says, counted from the scene's start" do
    assert_equal 0.9, @scene.at("tarjeta")
    assert_equal 1.6, @scene.at("tarjeta$")
    assert_equal 2.5, @scene.at("tarjeta#2")
    assert_equal 1.2, @scene.at("tarjeta+0.3")
    assert_equal 3.0, @scene.at("tarjeta#2$-0.2")
    assert_equal 4.0, @scene.at("sí")
  end

  test "or at the scene's start, or when it stops talking" do
    assert_equal 0.0, @scene.at
    assert_equal 1.5, @scene.at("+1.5")
    assert_equal 4.3, @scene.at("$")
    assert_equal 3.8, @scene.at("$-0.5")
  end

  test "a word the scene doesn't say is an error that names the scene and the word" do
    error = assert_raises(ArgumentError) { @scene.at("empresa") }
    assert_equal %(The scene "cards" doesn't say "empresa"), error.message
    assert_raises(ArgumentError) { @scene.at("tarjeta#3") }
    assert_raises(ArgumentError) { @scene.at("dos palabras") }
  end

  test "its demo's cues are when each of them is said, with how far into its loop the demo is then" do
    scene = IntroVideo::Scene.new(key: "cards", title: "Las tarjetas", says: "Una tarjeta. Sí.", start: 10.0, length: 6.0,
      words: [ [ "una", 10.5, 10.8 ], [ "tarjeta", 10.9, 11.6 ], [ "sí", 14.0, 14.3 ] ], cues: { "" => 0, "tarjeta-0.4" => 9, "$" => 90 })

    assert_equal [ [ 0.0, 0 ], [ 0.5, 9 ], [ 4.3, 90 ] ], scene.cues
    assert_nil @scene.cues
  end

  test "a word is looked for without its punctuation or its capitals" do
    assert_equal "tocás", IntroVideo::Scene.plain("¿Tocás?")
    assert_equal "publicar", IntroVideo::Scene.plain("Publicar.")
  end
end
