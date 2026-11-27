require "test_helper"

class BlockTest < ActiveSupport::TestCase
  test "finds the class for each type" do
    assert_equal Block::Event, Block.class_for("event")
    assert_equal Block::People, Block.class_for(:people)
    assert_nil Block.class_for("date")
    assert_equal Block::TYPES, Block::TYPES.map { |key| Block.class_for(key).new.type_key }
  end

  test "a new block starts empty, last in its topic" do
    text = topics(:about).blocks.create!(type: "Block::Text")
    list = topics(:about).blocks.create!(type: "Block::List")

    assert_equal "", text.content
    assert_equal [], list.content
    assert_equal [ 3, 4 ], [ text.position, list.position ]
    assert text.empty?
  end

  test "each shape takes only its own content" do
    valid = {
      Block::Text => "Hola", Block::List => [ "uno", "dos" ], Block::Todo => [ [ false, "Llamar" ] ],
      Block::Event => [ [ "15 ene 2027", "Vence" ] ], Block::Link => [ "example.com" ]
    }
    valid.each { |klass, content| assert klass.new(topic: topics(:about), content: content).valid?, klass.name }

    invalid = {
      Block::Text => [ "Hola" ], Block::List => "uno", Block::Todo => [ [ "no", "Llamar" ] ],
      Block::People => [ [ "Solo el nombre" ] ], Block::Picture => [ [ 0, "No está adjunta" ] ]
    }
    invalid.each { |klass, content| assert_not klass.new(topic: topics(:about), content: content).valid?, klass.name }
  end

  test "a file's row points at one of its own files" do
    assert blocks(:papers_picture).valid?
    assert_equal "photo.jpg", blocks(:papers_picture).files.first.filename.to_s
  end

  test "plain text and peek read each type" do
    assert_equal "Firmar el acta\nPedir la copia", blocks(:papers_todo).plain_text
    assert_equal "$1.200.000 el alquiler", blocks(:shed_numbers).plain_text
    assert_equal "15 ene 2027: Vence", Block::Event.new(content: [ [ "15 ene 2027", "Vence" ] ]).plain_text
    assert_equal "El acta firmada", blocks(:papers_picture).plain_text
    assert_equal "", blocks(:papers_picture).peek
    assert_equal "Firmar el acta · Pedir la copia", blocks(:papers_todo).peek
  end

  test "empty means nothing written" do
    assert Block::Todo.new(content: [ [ false, " " ] ]).empty?
    assert Block::People.new(content: [ [ "", "" ] ]).empty?
    assert_not Block::People.new(content: [ [ "", "Contador" ] ]).empty?
    assert_not blocks(:papers_picture).empty?
  end
end
