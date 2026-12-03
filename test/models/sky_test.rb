require "test_helper"

class SkyTest < ActiveSupport::TestCase
  test "the sun rises and sets in Mendoza when it does, in summer and in winter" do
    summer = Sky.new(Time.zone.parse("2026-11-27 12:00"))
    assert_in_delta Time.zone.parse("2026-11-27 06:15"), summer.sunrise, 10.minutes
    assert_in_delta Time.zone.parse("2026-11-27 20:30"), summer.sunset, 10.minutes

    winter = Sky.new(Time.zone.parse("2026-06-21 12:00"))
    assert_in_delta Time.zone.parse("2026-06-21 08:35"), winter.sunrise, 10.minutes
    assert_in_delta Time.zone.parse("2026-06-21 18:35"), winter.sunset, 10.minutes
  end

  test "dawn and dusk last from an hour before sunrise or sunset to an hour after" do
    noon = Sky.new(Time.zone.parse("2026-11-27 12:00"))

    assert_equal "night", Sky.new(noon.sunrise - 61.minutes).part
    assert_equal "dawn", Sky.new(noon.sunrise - 59.minutes).part
    assert_equal "dawn", Sky.new(noon.sunrise + 59.minutes).part
    assert_equal "day", Sky.new(noon.sunrise + 61.minutes).part
    assert_equal "day", noon.part
    assert_equal "day", Sky.new(noon.sunset - 61.minutes).part
    assert_equal "dusk", Sky.new(noon.sunset - 59.minutes).part
    assert_equal "dusk", Sky.new(noon.sunset + 59.minutes).part
    assert_equal "night", Sky.new(noon.sunset + 61.minutes).part
    assert_equal "night", Sky.new(Time.zone.parse("2026-11-27 23:59")).part
    assert_equal "night", Sky.new(Time.zone.parse("2026-11-28 00:01")).part
  end

  test "the greeting's time of day turns with the sky, and to evening at 1 pm" do
    noon = Sky.new(Time.zone.parse("2026-11-30 12:00"))

    assert_equal "night", Sky.new(noon.sunrise - 61.minutes).time_of_day
    assert_equal "day", Sky.new(noon.sunrise - 59.minutes).time_of_day
    assert_equal "day", Sky.new(Time.zone.parse("2026-11-30 12:59")).time_of_day
    assert_equal "evening", Sky.new(Time.zone.parse("2026-11-30 13:00")).time_of_day
    assert_equal "evening", Sky.new(noon.sunset + 59.minutes).time_of_day
    assert_equal "night", Sky.new(noon.sunset + 61.minutes).time_of_day
  end

  test "the development panel's parts of the day are each at a moment of today in that part" do
    now = Time.zone.parse("2026-11-27 15:00")

    assert_equal %w[ dawn day dusk night ], Sky::PARTS.map { |part| Sky.new(Sky.at(part, now)).part }
    assert_equal %w[ day day evening night ], Sky::PARTS.map { |part| Sky.new(Sky.at(part, now)).time_of_day }
    assert_equal now.to_date, Sky.at("night", now).to_date
    assert_nil Sky.at("noon", now)
  end
end
