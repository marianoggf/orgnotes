require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "the part of the day is the sky's" do
    assert_equal "evening", part_of_day(Time.zone.parse("2026-11-30 20:01"))
    assert_equal "night", part_of_day(Time.zone.parse("2026-11-30 23:00"))
  end

  test "what a version changed is one line, its parts grouped by what happened to them" do
    assert_equal "Sin cambios", version_changes([])
    assert_equal "Cambió el nombre · Cambió: Texto, Fechas · Agregó: Videos",
      version_changes([ [ :title ], [ :changed, "text" ], [ :changed, "event" ], [ :added, "video" ] ])
  end
end
