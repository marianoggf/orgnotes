require "test_helper"

class Organization::ImportTest < ActiveSupport::TestCase
  setup do
    @folder = file_fixture("seed")
  end

  test "loads the organizations, their entries in order, and their files" do
    result = Organization::Import.new(@folder).run

    assert_equal [ 1, 2, 6, 4, 0 ], result.to_a
    demo = Organization.find_by!(slug: "demo")
    assert_equal [ "Demo S.A.", "DE", "Mendoza", 1980, [ "Prueba" ], "DEMO S.A." ],
      [ demo.name, demo.initials, demo.city, demo.founded, demo.tags, demo.legal_name ]
    assert demo.cover.attached?
    assert_equal Time.zone.local(2026, 9, 23, 12), demo.updated_at

    about, papers = demo.topics.saved.ordered
    assert_equal [ "A qué se dedican", 1, Time.zone.local(2026, 3, 4, 12) ], [ about.title, about.position, about.updated_at ]
    assert_equal [ "Papeles", 2 ], [ papers.title, papers.position ]
    assert_equal [ kinds(:general), kinds(:decisions) ], [ about.kind, papers.kind ], "an entry without a kind is General"
    assert_equal %w[text event picture picture], about.blocks.map(&:type_key)
    assert_equal [ [ "4 mar 2026", "Primera visita" ] ], about.blocks.second.content

    pictures = about.blocks.last(2)
    assert_equal [ [ "El campo" ], [ "" ] ], pictures.map { |picture| picture.content.map(&:last) }
    assert_equal pictures.map { |picture| picture.files.blobs.ids }, pictures.map { |picture| picture.content.map(&:first) }
    document = papers.blocks.first
    assert_equal [ "Block::Document", "Acta de asamblea", "acta.pdf" ], [ document.type, document.content.first.last, document.files.first.filename.to_s ]
  end

  test "running it again adds nothing" do
    Organization::Import.new(@folder).run

    assert_no_difference [ "Organization.count", "Topic.count", "Block.count", "ActiveStorage::Attachment.count" ] do
      assert_equal 2, Organization::Import.new(@folder).run.skipped
    end
  end

  test "a kind that isn't in the app stops it before anything is loaded" do
    kinds(:decisions).update!(name: "Resoluciones")

    error = assert_raises(Organization::Import::UnknownKind) { Organization::Import.new(@folder).run }

    assert_match "there's no kind called Decisiones", error.message
    assert_nil Organization.find_by(slug: "demo")
  end

  test "a missing file stops it before anything is loaded" do
    error = assert_raises(Organization::Import::MissingFile) { Organization::Import.new(file_fixture("broken_seed")).run }

    assert_match "broken/archivos/missing.pdf is missing", error.message
    assert_nil Organization.find_by(slug: "broken")
  end
end
