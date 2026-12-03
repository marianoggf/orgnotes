# The sky behind every page at a given time, in Mendoza (decision 66): "dawn" from an hour before sunrise to an hour
# after, "dusk" the same around sunset, "day" between them and "night" the rest. Sunrise and sunset come from the
# NOAA's solar equations, which are within a minute or two, plenty for the colour of a background.
class Sky
  LATITUDE = -32.89
  LONGITUDE = -68.83
  TWILIGHT = 1.hour
  PARTS = %w[ dawn day dusk night ].freeze

  # A moment of today in each part, for the development panel (decision 101): sunrise, 11 am, sunset, and two hours
  # after it. Nil for anything else.
  def self.at(part, now = Time.current)
    sky = new(now)
    case part
    when "dawn" then sky.sunrise
    when "day" then now.change(hour: 11)
    when "dusk" then sky.sunset
    when "night" then sky.sunset + 2.hours
    end
  end

  attr_reader :time

  def initialize(time = Time.current)
    @time = time
  end

  def part
    if time.between?(sunrise - TWILIGHT, sunrise + TWILIGHT) then "dawn"
    elsif time.between?(sunset - TWILIGHT, sunset + TWILIGHT) then "dusk"
    elsif time.between?(sunrise, sunset) then "day"
    else "night"
    end
  end

  # The home page's greeting and its header's sun or moon (decision 27), on the same clock as the sky (decision 68):
  # "night" while the sky is night, "evening" from 1 pm and at dusk, "day" otherwise, dawn included.
  def time_of_day
    if part == "night" then "night"
    elsif part == "dusk" || time.hour >= 13 then "evening"
    else "day"
    end
  end

  def sunrise
    @sunrise ||= at_minutes(720 - 4 * (LONGITUDE + hour_angle) - equation_of_time)
  end

  def sunset
    @sunset ||= at_minutes(720 - 4 * (LONGITUDE - hour_angle) - equation_of_time)
  end

  private
    def date
      time.in_time_zone.to_date
    end

    # The year's angle at noon, in radians.
    def gamma
      2 * Math::PI / (date.leap? ? 366 : 365) * (date.yday - 1)
    end

    # Minutes the sun runs ahead of or behind the clock.
    def equation_of_time
      g = gamma
      229.18 * (0.000075 + 0.001868 * Math.cos(g) - 0.032077 * Math.sin(g) - 0.014615 * Math.cos(2 * g) -
        0.040849 * Math.sin(2 * g))
    end

    def declination
      g = gamma
      0.006918 - 0.399912 * Math.cos(g) + 0.070257 * Math.sin(g) - 0.006758 * Math.cos(2 * g) +
        0.000907 * Math.sin(2 * g) - 0.002697 * Math.cos(3 * g) + 0.00148 * Math.sin(3 * g)
    end

    # How far, in degrees, the sun turns between sunrise and noon (90.833° counts refraction and the sun's own size).
    def hour_angle
      lat = LATITUDE * Math::PI / 180
      cos = Math.cos(90.833 * Math::PI / 180) / (Math.cos(lat) * Math.cos(declination)) -
        Math.tan(lat) * Math.tan(declination)
      Math.acos(cos) * 180 / Math::PI
    end

    # Minutes after midnight UTC on the day, as a time in the app's zone.
    def at_minutes(minutes)
      (Time.utc(date.year, date.month, date.day) + minutes * 60).in_time_zone
    end
end
