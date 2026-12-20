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

  test "Christmas lasts from December 8 to January 6" do
    { "2026-12-07 23:59" => false, "2026-12-08 00:00" => true, "2026-12-25 12:00" => true, "2026-12-31 23:59" => true,
      "2027-01-01 00:00" => true, "2027-01-06 23:59" => true, "2027-01-07 00:00" => false, "2026-06-21 12:00" => false
    }.each do |time, christmas|
      assert_equal christmas, Sky.new(Time.zone.parse(time)).christmas?, time
    end
  end

  test "at Christmas the sky is the night's at any hour, and the greeting is the season's" do
    %w[ 06:00 11:00 15:00 20:40 23:00 ].each do |hour|
      sky = Sky.new(Time.zone.parse("2026-12-19 #{hour}"))

      assert_equal %w[ night night christmas ], [ sky.part, sky.time_of_day, sky.greeting ], hour
    end

    assert_equal %w[ day evening night ], %w[ 11:00 15:00 23:00 ].map { |hour| Sky.new(Time.zone.parse("2026-11-27 #{hour}")).greeting }
  end

  test "the development panel's Christmas is this year's Christmas Eve, from any day" do
    now = Time.zone.parse("2026-06-21 15:00")

    assert_equal Time.zone.parse("2026-12-24 22:00"), Sky.at("christmas", now)
    assert Sky.new(Sky.at("christmas", now)).christmas?
    assert_equal [ *Sky::PARTS, "christmas" ], Sky::PICKS
  end
end
