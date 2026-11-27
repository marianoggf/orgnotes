module ApplicationHelper
  # The prototype's soft colours: background, foreground and tint. An organization's cover blends its own
  # background into the next one's.
  HUES = [
    %w[#e2ebfa #2f5aa8 #f3f7fd], %w[#fde5d8 #b0532c #fef5f0], %w[#dcf1e6 #2d7652 #f2faf6],
    %w[#ebe5fa #6248ad #f8f5fd], %w[#faefcf #87631a #fdf9ec], %w[#fae2e9 #a63e5f #fdf4f6]
  ].freeze

  def hue_style(organization)
    bg, fg, tint = HUES[organization.hue % HUES.size]
    "--h-bg:#{bg};--h-fg:#{fg};--h-tint:#{tint};--h-bg2:#{HUES[(organization.hue + 1) % HUES.size].first}"
  end

  # Up to two letters from a name: "Cristina Ferrari" is "CF".
  def initials_for(name)
    name.to_s.delete("&").split.first(2).map { |word| word[0] }.join.upcase
  end

  def monogram_for(organization)
    organization.initials.presence || initials_for(organization.name)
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

  # An image shown on an element as its background (a logo in a monogram, a cover), the prototype's way.
  def image_style(attachment)
    "--img: url('#{url_for(attachment)}')" if attachment.attached?
  end
end
