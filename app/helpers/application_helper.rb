module ApplicationHelper
  # Who may shoot the condor down (decision 69): a secret for him alone.
  CONDOR_HUNTER = "mauricio_201@gmail.com".freeze

  # What a toast may say when the condor falls, one picked at random by the landscape controller; nil for everyone
  # but the hunter, so the page tells nobody else.
  def condor_shots
    t("layouts.application.condor_shots") if Current.user&.email == CONDOR_HUNTER
  end

  # Whether the sun's welcome answers "Tomatelas, sol. Gil" with the hunter's own lines (decision 102): for him, and on
  # the development panel's pages when it's played as his.
  def welcome_hunter?
    Current.user&.email == CONDOR_HUNTER || (dev_panel? && session[:welcome_as] == "hunter")
  end

  # Who sees something of their own in the landscape, and what (decision 87): a glider for Mauricio, the family's Jeep
  # on a mountain road for Natalia, her Strada over the mountains for Cristina. Each is a partial in shared/, rendered
  # only on that user's pages, and on the development panel's, which gets them all (decision 101).
  LANDSCAPE_GUESTS = {
    "mauricio_201@gmail.com" => "glider", "nataliagonzalezferrari@gmail.com" => "jeep", "crisnamama@gmail.com" => "strada"
  }.freeze

  def landscape_guests
    dev_panel? ? LANDSCAPE_GUESTS.values : Array(LANDSCAPE_GUESTS[Current.user&.email])
  end

  # The time the sky shows: now, or the part of the day picked on the development panel (decision 101).
  def sky_time
    (Sky.at(session[:sky]) if dev_panel?) || Time.current
  end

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

  # A day of the bell's list (decision 116): "Hoy", "Ayer", or its weekday and number, "Martes 1".
  def news_day(date)
    days = (Date.current - date).to_i
    days.zero? ? t("saved_when.today") : days == 1 ? t("saved_when.yesterday") : l(date, format: "%A %-d").upcase_first
  end

  # What a version changed (Topic::Version#changes_since), in one line: "Cambió el nombre · Cambió: Texto, Fechas".
  def version_changes(changes)
    return t("topics.versions.changes.none") if changes.empty?

    changes.group_by(&:first).map do |change, all|
      types = all.filter_map(&:second).uniq.map { |type| t("blocks.types.#{type}") }
      types.any? ? t("topics.versions.changes.#{change}", types: types.join(", ")) : t("topics.versions.changes.#{change}")
    end.join(" · ")
  end

  # The Andes at the foot of every page (shared/_landscape), the far range and the near one, in a 1600x140 box. The
  # video's home page stands on them too.
  def landscape_hill(range)
    {
      far: "M0 140 L0 96 L120 60 L210 88 L330 40 L430 84 L560 52 L700 92 L820 46 L940 80 L1060 30 L1180 78 L1300 56 L1420 90 L1520 62 L1600 80 L1600 140Z",
      near: "M0 140 L0 116 L160 92 L300 118 L470 88 L640 120 L800 96 L980 122 L1140 90 L1320 118 L1480 100 L1600 112 L1600 140Z"
    }.fetch(range)
  end

  # The part of the day for the home page's greeting and the mountains' colours, on the sky's clock (Sky#time_of_day).
  def part_of_day(time = sky_time)
    Sky.new(time).time_of_day
  end

  # Whether the landscape is the Christmas one (decision 134).
  def christmas?(time = sky_time)
    Sky.new(time).christmas?
  end

  # What the home page's sky says: "¡Buen día!" and the like, or the season's greeting at Christmas.
  def greeting(time = sky_time)
    t("organizations.index.greeting.#{Sky.new(time).greeting}")
  end

  # An image shown on an element as its background (a logo in a monogram, a cover), the prototype's way: its lighter
  # copy, at an address that doesn't change, so the browser keeps it (decision 98). An image libvips can't read
  # (an SVG) is shown as it is.
  def image_style(attachment)
    return unless attachment.attached?

    image = attachment.variable? ? attachment.variant(:display) : attachment
    "--img: url('#{rails_storage_proxy_path(image)}')"
  end
end
