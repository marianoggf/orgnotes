module ApplicationHelper
  # The colours a logo or a cover can take (Organization::HUES of them): background, foreground and tint. Blue,
  # the first, is every company page's own. A cover blends its colour's background into the one before it.
  HUES = [ %w[#e2ebfa #2f5aa8 #f3f7fd], %w[#ebe5fa #6248ad #f8f5fd], %w[#dcf1e6 #2d7652 #f2faf6], %w[#fde5d8 #b0532c #fef5f0] ].freeze

  def hue_style(hue)
    bg, fg, tint = HUES[hue]
    "--h-bg:#{bg};--h-fg:#{fg};--h-tint:#{tint};--h-bg2:#{HUES[hue - 1].first}"
  end

  # How an organization's logo or cover looks: its colour, and its image when it has one.
  def look_style(organization, kind)
    [ hue_style(organization.public_send("#{kind}_hue")), image_style(organization.public_send(kind)),
      (initials_style(organization.initials_colour) if kind == :logo) ].compact.join(";")
  end

  # Up to two letters from a name: "Cristina Ferrari" is "CF".
  def initials_for(name)
    name.to_s.delete("&").split.first(2).map { |word| word[0] }.join.upcase
  end

  # Someone's picture in a circle, or their initials until they upload one.
  def avatar_for(user, **options)
    tag.span initials_for(user.name), **options, class: [ "me-av", options[:class], ("has-image" if user.avatar.attached?) ],
      style: image_style(user.avatar)
  end

  # The colours the initials can take (Organization::INITIALS_COLOURS of them): white, black, then the hues' own.
  INITIALS_COLOURS = [ "#ffffff", "#1f1f1f", *HUES.map(&:second) ].freeze

  # The initials' colour picked, if any, with no shadow: the shadow is only for the white that a logo gets by itself.
  def initials_style(colour)
    "--i-fg:#{INITIALS_COLOURS[colour]};--i-shadow:none" if colour
  end

  # How long ago, the prototype's way: "hoy", "ayer", "hace 3 días", "hace una semana", "hace 2 meses"…
  def ago(time)
    days = (Date.current - time.to_date).to_i
    if days <= 0 then t("ago.today")
    elsif days == 1 then t("ago.yesterday")
    elsif days < 7 then t("ago.days", count: days)
    elsif days < 30 then t("ago.weeks", count: (days / 7.0).round)
    elsif days < 365 then t("ago.months", count: (days / 30.0).round)
    else t("ago.years")
    end
  end

  # When a version was saved, for the card's history: "Hoy 15:42", "Ayer 15:42" or "3/11 15:42".
  def saved_when(time)
    days = (Date.current - time.to_date).to_i
    day = days.zero? ? t("saved_when.today") : days == 1 ? t("saved_when.yesterday") : l(time.to_date, format: "%-d/%-m")
    "#{day} #{l(time, format: "%H:%M")}"
  end

  # The part of the day in Buenos Aires, for the home page's greeting: "day" from 6 am, "evening" from 1 pm, "night"
  # from 8 pm.
  def part_of_day(time = Time.current)
    case time.hour
    when 6...13 then "day"
    when 13...20 then "evening"
    else "night"
    end
  end

  # An image shown on an element as its background (a logo in a monogram, a cover), the prototype's way.
  def image_style(attachment)
    "--img: url('#{url_for(attachment)}')" if attachment.attached?
  end
end
