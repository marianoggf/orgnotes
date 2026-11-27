require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "the part of the day turns at 6 am, 1 pm and 8 pm, Buenos Aires time" do
    assert_equal "day", part_of_day(Time.zone.parse("2026-11-27 12:59"))
    assert_equal "evening", part_of_day(Time.zone.parse("2026-11-27 13:00"))
    assert_equal "evening", part_of_day(Time.zone.parse("2026-11-27 19:59"))
    assert_equal "night", part_of_day(Time.zone.parse("2026-11-27 20:00"))
    assert_equal "night", part_of_day(Time.zone.parse("2026-11-27 05:59"))
    assert_equal "day", part_of_day(Time.zone.parse("2026-11-27 06:00"))
  end
end
