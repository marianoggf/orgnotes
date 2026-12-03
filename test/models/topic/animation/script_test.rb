require "test_helper"

class Topic::Animation::ScriptTest < ActiveSupport::TestCase
  def scene(technique, **fields)
    { "technique" => technique, "says" => "Una frase." }.merge(fields.stringify_keys)
  end

  def script(*scenes, pictures: [])
    Topic::Animation::Script.new({ "scenes" => scenes }, pictures: pictures)
  end

  test "a script of known techniques, filled in, is valid" do
    valid = script(
      scene("cover", title: "Papeles", subtitle: "Lo que firmamos"),
      scene("people", rows: [ { "name" => "Cristina Ferrari", "role" => "Socia" } ]),
      scene("timeline", rows: [ { "date" => "1990", "text" => "Empieza" }, { "date" => "2026", "text" => "Hoy" } ]),
      scene("number", value: "1.200", label: "hectáreas"),
      scene("place", name: "El campo", address: "Uspallata, Mendoza"),
      scene("phrase", text: "Todo empezó con una vaca."),
      scene("closing", text: "Hasta la próxima")
    )

    assert valid.valid?, valid.errors.to_sentence
  end

  test "it says what's wrong, for Claude to write it again" do
    errors = script(
      scene("dance"),
      scene("list", items: [ "Uno" ], says: "x" * 230),
      scene("photo", picture: 2, caption: "")
    ).errors

    assert_includes errors, "Scene 1: \"dance\" isn't a technique. The techniques: #{Topic::Animation::Script::TECHNIQUES.keys.join(", ")}."
    assert_includes errors, "Scene 2: \"says\" is 230 characters; 220 at most."
    assert_includes errors, "Scene 2: \"items\" must have 2 to 6 entries; it has 1."
    assert_includes errors, "Scene 3: \"picture\" must be the number of one of the card's 0 pictures."
    assert_includes errors, "Scene 3: \"caption\" is empty."
    assert_empty script(scene("cover", title: "A", subtitle: "B"), scene("phrase", text: "C"), scene("closing", text: "D")).errors
    assert_includes script(scene("closing", text: "D")).errors, "Write 3 to 8 scenes; there are 1."
  end

  test "everything the voice says is about a minute at most" do
    long = Array.new(5) { scene("phrase", text: "Algo", says: "x" * 210) }

    assert_includes script(*long).errors, "Everything the voice says is 1050 characters; it must be 1000 at most."
  end

  test "kept, each scene has its time and each photo its picture's file" do
    photo = active_storage_blobs(:photo)
    kept = script(scene("cover", title: "A", subtitle: "B"), scene("photo", picture: 1, caption: "C"), pictures: [ photo ]).kept([ [ 0.0, 2.5 ], [ 2.5, 3.0 ] ])

    assert_equal [ 0.0, 2.5 ], kept["scenes"].map { |scene| scene["start"] }
    assert_equal photo.id, kept["scenes"].second["picture"]
    assert_equal 5.5, kept["length"]
  end

  test "the schema offers every technique with its fields" do
    scenes = Topic::Animation::Script.schema[:properties][:scenes][:items][:anyOf]

    assert_equal Topic::Animation::Script::TECHNIQUES.keys, scenes.map { |scene| scene[:properties]["technique"][:enum].first }
    assert scenes.all? { |scene| scene[:additionalProperties] == false && scene[:required] == scene[:properties].keys }
  end
end
