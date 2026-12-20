require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "the part of the day is the sky's" do
    assert_equal "evening", part_of_day(Time.zone.parse("2026-11-30 20:01"))
    assert_equal "night", part_of_day(Time.zone.parse("2026-11-30 23:00"))
  end

  test "the greeting is the part of the day's, and at Christmas the season's, under the night's sky" do
    assert_equal "¡Buenas tardes!", greeting(Time.zone.parse("2026-11-30 20:01"))
    assert_not christmas?(Time.zone.parse("2026-11-30 20:01"))

    noon = Time.zone.parse("2026-12-25 12:00")
    assert_equal [ "¡Felices fiestas!", "night", true ], [ greeting(noon), part_of_day(noon), christmas?(noon) ]
  end

  test "an image is shown through its lighter copy, at an address that doesn't change" do
    logo = organizations(:aldea).logo
    logo.attach(io: file_fixture("photo.jpg").open, filename: "photo.jpg")

    assert_match %r{\A--img: url\('/rails/active_storage/representations/proxy/[^']+/photo\.jpg'\)\z}, image_style(logo)
    assert_equal image_style(logo), image_style(organizations(:aldea).reload.logo)
  end

  test "an image libvips can't read is shown as it is, and none shows nothing" do
    logo = organizations(:aldea).logo
    assert_nil image_style(logo)

    logo.attach(io: StringIO.new("<svg xmlns='http://www.w3.org/2000/svg'/>"), filename: "logo.svg", content_type: "image/svg+xml")
    assert_match %r{/rails/active_storage/blobs/proxy/[^']+/logo\.svg}, image_style(logo)
  end

  test "what a version changed is one line, its parts grouped by what happened to them" do
    assert_equal "Sin cambios", version_changes([])
    assert_equal "Cambió el nombre · Cambió: Texto, Fechas · Agregó: Videos",
      version_changes([ [ :title ], [ :changed, "text" ], [ :changed, "event" ], [ :added, "video" ] ])
  end
end
