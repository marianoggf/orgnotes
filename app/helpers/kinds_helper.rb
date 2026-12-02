module KindsHelper
  # What goes in a kind, in the tooltip its pill shows on hover (decision 72): in the list, on the card's page, and on
  # the form, both on its pill and on each kind of its menu.
  def kind_tip(kind, **options)
    tag.span kind.description, class: "kind-tip", role: "tooltip", **options
  end
end
