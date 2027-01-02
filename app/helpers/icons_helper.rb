# The prototype's line icons, drawn on a 24px grid with the current colour.
module IconsHelper
  ICONS = {
    text: '<path d="M5 7h14M5 12h14M5 17h9"/>',
    search: '<circle cx="11" cy="11" r="6.5"/><path d="M16 16l4.5 4.5"/>',
    list: '<circle cx="5.5" cy="7" r="1"/><circle cx="5.5" cy="12" r="1"/><circle cx="5.5" cy="17" r="1"/><path d="M10 7h9M10 12h9M10 17h9"/>',
    todo: '<rect x="4" y="4" width="16" height="16" rx="4.5"/><path d="m8.5 12 2.5 2.5 4.5-5"/>',
    people: '<circle cx="9" cy="8.5" r="3.2"/><path d="M3.5 19.5c.8-3 3-4.6 5.5-4.6s4.7 1.6 5.5 4.6"/><circle cx="16.8" cy="9.5" r="2.4"/><path d="M16 14.7c2.3.1 3.8 1.6 4.4 4.3"/>',
    event: '<rect x="4" y="5.5" width="16" height="14.5" rx="3.5"/><path d="M4 10.5h16M9 3.5v4M15 3.5v4"/>',
    link: '<path d="M10.5 13.5a4 4 0 0 0 5.6 0l2.6-2.6a4 4 0 0 0-5.6-5.6l-1 1"/><path d="M13.5 10.5a4 4 0 0 0-5.6 0l-2.6 2.6a4 4 0 0 0 5.6 5.6l1-1"/>',
    number: '<path d="M6 19.5V12M12 19.5V5M18 19.5v-5"/>',
    picture: '<rect x="3.5" y="5" width="17" height="14" rx="3.5"/><circle cx="9" cy="10" r="1.6"/><path d="m20.5 15.5-4.5-4.5-8.5 8"/>',
    video: '<rect x="3.5" y="5" width="17" height="14" rx="3.5"/><path d="m10.3 9.4 4.4 2.6-4.4 2.6Z"/>',
    audio: '<path d="M4 10.5v3M8 7.5v9M12 4.5v15M16 8v8M20 10.5v3"/>',
    document: '<path d="M7 3.5h6.5L18 8v11a1.5 1.5 0 0 1-1.5 1.5h-9A1.5 1.5 0 0 1 6 19V5a1.5 1.5 0 0 1 1-1.5Z"/><path d="M13 3.5V8h5M9 12.5h6M9 16h6"/>',
    place: '<path d="M12 20.5s-6-5.4-6-10.5a6 6 0 0 1 12 0c0 5.1-6 10.5-6 10.5Z"/><circle cx="12" cy="10" r="2.2"/>',
    # The kinds' (Kind#icon).
    info: '<circle cx="12" cy="12" r="8.5"/><path d="M12 11v5.5M12 7.8v.1"/>',
    decision: '<path d="M12 4v16M8.5 20h7M5 7h14"/><path d="m5 7-2.5 6a2.5 2.5 0 0 0 5 0Z"/><path d="m19 7-2.5 6a2.5 2.5 0 0 0 5 0Z"/>',
    stamp: '<path d="M10 4.5h4l-.8 7h-2.4Z"/><path d="M5 14a1.5 1.5 0 0 1 1.5-1.5h11A1.5 1.5 0 0 1 19 14v2.5H5Z"/><path d="M6.5 20h11"/>',
    money: '<circle cx="12" cy="12" r="8.5"/><path d="M14.6 9.3c-.5-.9-1.5-1.5-2.6-1.5-1.5 0-2.6.8-2.6 2 0 2.8 5.3 1.5 5.3 4.3 0 1.2-1.1 2.1-2.7 2.1-1.2 0-2.2-.6-2.7-1.5M12 6.2v1.6M12 16.3v1.5"/>',
    house: '<path d="M4 11 12 4.5l8 6.5"/><path d="M6 9.5V19a1 1 0 0 0 1 1h10a1 1 0 0 0 1-1V9.5"/><path d="M10 20v-5h4v5"/>',
    badge: '<rect x="3.5" y="5.5" width="17" height="13" rx="3"/><circle cx="9" cy="10.8" r="2"/><path d="M5.8 15.5c.6-1.3 1.8-2 3.2-2s2.6.7 3.2 2M14.5 10h3M14.5 13.5h3"/>',
    contract: '<path d="M7 3.5h10a1.5 1.5 0 0 1 1.5 1.5v14a1.5 1.5 0 0 1-1.5 1.5H7A1.5 1.5 0 0 1 5.5 19V5A1.5 1.5 0 0 1 7 3.5Z"/><path d="M9 8h6M9 11.5h6M8.8 16.8c.9-1.5 1.7-1.5 2.1-.4.4 1.1 1.1 1.1 1.9-.2.5.9 1.2 1 2.4.6"/>',
    shield: '<path d="M12 3.5 5.5 6v5.5c0 4.2 2.8 7.4 6.5 9 3.7-1.6 6.5-4.8 6.5-9V6Z"/><path d="m9 12 2.2 2.2 3.8-4"/>',
    gavel: '<path d="m12.5 4.5 7 7M10 7l7 7M11.3 5.8l-3.5 3.5 6.9 6.9 3.5-3.5"/><path d="m11.2 12.7-6.4 6.4a1.3 1.3 0 0 1-1.9-1.9l6.4-6.4M12.5 20.5h8"/>',
    truck: '<path d="M3.5 6.5h10.5v10H3.5Z"/><path d="M14 9.5h3.6l2.9 3.3v3.7H14"/><circle cx="7.3" cy="17.6" r="1.7"/><circle cx="16.8" cy="17.6" r="1.7"/>',
    contacts: '<path d="M7.5 3.5h10a1.5 1.5 0 0 1 1.5 1.5v14a1.5 1.5 0 0 1-1.5 1.5h-10A1.5 1.5 0 0 1 6 19V5a1.5 1.5 0 0 1 1.5-1.5Z"/><circle cx="12.5" cy="10" r="2.3"/><path d="M8.8 16.5c.7-1.7 2.1-2.6 3.7-2.6s3 .9 3.7 2.6M4 8h3.5M4 12h3.5M4 16h3.5"/>',
    plus: '<path d="M12 5.5v13M5.5 12h13"/>',
    down: '<path d="m7 10 5 5 5-5"/>',
    remove: '<path d="M7 7l10 10M17 7 7 17"/>',
    spark: '<path d="M12 3.5c.6 3.9 2.6 5.9 6.5 6.5-3.9.6-5.9 2.6-6.5 6.5-.6-3.9-2.6-5.9-6.5-6.5 3.9-.6 5.9-2.6 6.5-6.5Z"/><path d="M18.5 15.5c.3 1.6 1 2.3 2.5 2.5-1.5.2-2.2.9-2.5 2.5-.3-1.6-1-2.3-2.5-2.5 1.5-.2 2.2-.9 2.5-2.5Z"/>',
    mic: '<rect x="9" y="3.5" width="6" height="11" rx="3"/><path d="M5.5 11.5a6.5 6.5 0 0 0 13 0M12 18v2.5"/>',
    stop: '<rect x="7" y="7" width="10" height="10" rx="2.5" fill="currentColor"/>',
    play: '<path d="M8 5.2v13.6a.8.8 0 0 0 1.2.7l10.6-6.8a.8.8 0 0 0 0-1.4L9.2 4.5a.8.8 0 0 0-1.2.7Z" fill="currentColor"/>',
    pause: '<path d="M8.5 5.5v13M15.5 5.5v13" stroke-width="3"/>',
    again: '<path d="M5 12a7 7 0 1 0 2.2-5.1"/><path d="M5 5v4.2h4.2"/>',
    check: '<path d="m6 12.5 4 4 8-9"/>',
    trash: '<path d="M4.5 7h15M9.5 7V5a1 1 0 0 1 1-1h3a1 1 0 0 1 1 1v2M6.5 7l.8 11.5A1.5 1.5 0 0 0 8.8 20h6.4a1.5 1.5 0 0 0 1.5-1.5L17.5 7"/>',
    more: '<circle cx="12" cy="5.5" r="1.2"/><circle cx="12" cy="12" r="1.2"/><circle cx="12" cy="18.5" r="1.2"/>',
    undo: '<path d="M9 14 4 9l5-5"/><path d="M4 9h10.5a5.5 5.5 0 0 1 0 11H11"/>',
    redo: '<path d="m15 14 5-5-5-5"/><path d="M20 9H9.5a5.5 5.5 0 0 0 0 11H13"/>',
    history: '<path d="M3.5 12a8.5 8.5 0 1 0 2.5-6"/><path d="M3.5 4.5V9H8"/><path d="M12 7.5V12l3 2"/>',
    open: '<path d="M14 4h6v6M20 4l-9 9"/><path d="M18 14v4.5a1.5 1.5 0 0 1-1.5 1.5h-11A1.5 1.5 0 0 1 4 18.5v-11A1.5 1.5 0 0 1 5.5 6H10"/>',
    view: '<path d="M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12Z"/><circle cx="12" cy="12" r="3"/>',
    grip: %w[6 12 18].map { |y| %(<circle cx="9" cy="#{y}" r="1.3" fill="currentColor" stroke="none"/><circle cx="15" cy="#{y}" r="1.3" fill="currentColor" stroke="none"/>) }.join,
    settings: '<circle cx="12" cy="12" r="3"/><path d="M12 3.5v2.2M12 18.3v2.2M20.5 12h-2.2M5.7 12H3.5M18 6l-1.6 1.6M7.6 16.4 6 18M18 18l-1.6-1.6M7.6 7.6 6 6"/>',
    bell: '<path d="M6.5 16.5V11a5.5 5.5 0 0 1 11 0v5.5l1.5 1.8H5z"/><path d="M10 20.5a2 2 0 0 0 4 0"/>',
    faq: '<circle cx="12" cy="12" r="8.5"/><path d="M9.7 9.4a2.4 2.4 0 0 1 4.6.9c0 1.6-2.3 2-2.3 3.4M12 16.6v.1"/>',
    lock: '<rect x="5" y="11" width="14" height="9" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
    thumbs_up: '<path d="M7 10v11"/><path d="M15 5.9 14 10h5.8a2 2 0 0 1 1.9 2.6l-2.3 8a2 2 0 0 1-1.9 1.4H4a2 2 0 0 1-2-2v-8a2 2 0 0 1 2-2h2.8a2 2 0 0 0 1.8-1.1L12 2a3.1 3.1 0 0 1 3 3.9Z"/>',
    thumbs_down: '<path d="M17 14V2"/><path d="M9 18.1 10 14H4.2a2 2 0 0 1-1.9-2.6l2.3-8A2 2 0 0 1 6.5 2H20a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2h-2.8a2 2 0 0 0-1.8 1.1L12 22a3.1 3.1 0 0 1-3-3.9Z"/>',
    logout: '<path d="M14 4.5h3.5a2 2 0 0 1 2 2v11a2 2 0 0 1-2 2H14"/><path d="M10 8 6 12l4 4M6 12h9.5"/>',
    copy: '<rect x="8.5" y="8.5" width="11" height="11" rx="2.5"/><path d="M15.5 8.5V6a1.5 1.5 0 0 0-1.5-1.5H6A1.5 1.5 0 0 0 4.5 6v8A1.5 1.5 0 0 0 6 15.5h2.5"/>',
    download: '<path d="M12 4v11M7.5 10.5 12 15l4.5-4.5"/><path d="M4.5 15.5v2a2 2 0 0 0 2 2h11a2 2 0 0 0 2-2v-2"/>',
    phone: '<rect x="7" y="3.5" width="10" height="17" rx="2.5"/><path d="M11 17.5h2"/>',
    attach: '<path d="M20 11.5l-7.8 7.8a5 5 0 0 1-7.1-7.1l8.5-8.5a3.3 3.3 0 0 1 4.7 4.7l-8.4 8.4a1.7 1.7 0 0 1-2.4-2.4l7.7-7.7"/>',
    upload: '<path d="M12 16V5M7.5 9.5 12 5l4.5 4.5M5 19h14"/>',
    send: '<path d="M12 19V5.5M6.5 11 12 5.5l5.5 5.5"/>',
    # Claude's sidebar, in the question about Claude's videos (decision 83).
    projects: '<path d="M8 4h8M6.5 7h11"/><path d="M5 10h14v8.5a1.5 1.5 0 0 1-1.5 1.5h-11A1.5 1.5 0 0 1 5 18.5Z"/>',
    library: '<rect x="3.5" y="5" width="4" height="14.5" rx="1"/><rect x="8.5" y="5" width="4" height="14.5" rx="1"/><path d="m14 5.6 3-.9 3.4 13.8-3 .9Z"/>',
    clock: '<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/>',
    plug: '<path d="m14.5 9.5 3-3M17.5 12.5l3-3M8 13.5 4 20"/><path d="m11 6.5 6.5 6.5-2 2a4.6 4.6 0 0 1-6.5-6.5Z"/>',
    dots: '<circle cx="5.5" cy="12" r="1.2"/><circle cx="12" cy="12" r="1.2"/><circle cx="18.5" cy="12" r="1.2"/>'
  }.freeze

  # The pencil and the close cross are drawn a little heavier.
  EDIT = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 20h4L19 9a2.8 2.8 0 0 0-4-4L4 16v4Z"/><path d="m13.5 6.5 4 4"/></svg>'
  CLOSE = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M6 6l12 12M18 6 6 18"/></svg>'
  # Claude's mark, drawn here: its rays of uneven length in its own orange, wherever the app says where Claude is
  # (the question about it, and Claude's screens in its videos, decision 83).
  CLAUDE = '<svg class="claude-mark" viewBox="0 0 24 24" fill="none" stroke="#d97757" stroke-width="2.3" stroke-linecap="round" aria-hidden="true">' \
    '<path d="M13.2 12.1L22.2 12.9"/><path d="M12.9 12.8L18.2 17.6"/><path d="M12.5 13.1L16.1 20.7"/><path d="M11.8 13.2L10.4 19.6"/>' \
    '<path d="M11.3 13.0L6.0 20.5"/><path d="M10.9 12.4L3.6 14.7"/><path d="M10.8 11.9L2.6 11.2"/><path d="M11.1 11.2L6.1 6.6"/>' \
    '<path d="M11.5 10.9L7.8 2.9"/><path d="M12.2 10.8L13.8 3.6"/><path d="M12.7 11.0L17.6 4.0"/><path d="M13.1 11.6L19.8 9.5"/></svg>'

  # WhatsApp's mark, in the menu's grey like the other icons, on "Compartir por WhatsApp" in a card's three dots (MAR-95).
  WHATSAPP = '<svg class="whatsapp-mark" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M17.472 14.382c-.297-.149-1.758-.867-2.03-.967-.273-.099-.471-.148-.67.15-.197.297-.767.966-.94 1.164-.173.199-.347.223-.644.075-.297-.15-1.255-.463-2.39-1.475-.883-.788-1.48-1.761-1.653-2.059-.173-.297-.018-.458.13-.606.134-.133.298-.347.446-.52.149-.174.198-.298.298-.497.099-.198.05-.371-.025-.52-.075-.149-.669-1.612-.916-2.207-.242-.579-.487-.5-.669-.51-.173-.008-.371-.01-.57-.01-.198 0-.52.074-.792.372-.272.297-1.04 1.016-1.04 2.479 0 1.462 1.065 2.875 1.213 3.074.149.198 2.096 3.2 5.077 4.487.709.306 1.262.489 1.694.625.712.227 1.36.195 1.871.118.571-.085 1.758-.719 2.006-1.413.248-.694.248-1.289.173-1.413-.074-.124-.272-.198-.57-.347m-5.421 7.403h-.004a9.87 9.87 0 0 1-5.031-1.378l-.361-.214-3.741.982.998-3.648-.235-.374a9.86 9.86 0 0 1-1.51-5.26c.001-5.45 4.436-9.884 9.888-9.884 2.64 0 5.122 1.03 6.988 2.898a9.825 9.825 0 0 1 2.893 6.994c-.003 5.45-4.437 9.884-9.885 9.884m8.413-18.297A11.815 11.815 0 0 0 12.05 0C5.495 0 .16 5.335.157 11.892c0 2.096.547 4.142 1.588 5.945L.057 24l6.305-1.654a11.882 11.882 0 0 0 5.683 1.448h.005c6.554 0 11.89-5.335 11.893-11.893a11.821 11.821 0 0 0-3.48-8.413Z"/></svg>'

  def icon(name)
    tag.svg(ICONS.fetch(name.to_sym).html_safe, class: "t-ico", viewBox: "0 0 24 24", fill: "none", stroke: "currentColor",
      "stroke-width": "1.8", "stroke-linecap": "round", "stroke-linejoin": "round", "aria-hidden": "true")
  end

  def edit_icon
    EDIT.html_safe
  end

  def close_icon
    CLOSE.html_safe
  end

  def claude_mark
    CLAUDE.html_safe
  end

  def whatsapp_mark
    WHATSAPP.html_safe
  end
end
