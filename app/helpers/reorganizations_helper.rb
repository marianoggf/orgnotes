module ReorganizationsHelper
  # The parts a change's miniature card shows (MAR-7).
  SHOWN = 4

  # A part in a line, for a change's miniature cards: its words, or its type's name when it has none, with a clip when
  # it holds files.
  def reorganization_line(block)
    text = block.peek.presence || t("blocks.types.#{block.type_key}")
    block.shape.in?(%i[ files script ]) ? safe_join([ icon(:attach), text.truncate(48) ]) : text.truncate(64)
  end

  # The cookie that keeps the offer to propose away, once its × closed it (Organization::Reorganization::OFFER_CLOSED_DAYS).
  def reorganization_offer_cookie(organization)
    "reorganization_offer_closed_#{organization.id}"
  end

  # What the form that asks for one for `organization` carries, so it asks first in the modal (shared/confirm): what it
  # does, as the note under the list says it, and a banner saying it isn't free, since it reads every card and its files.
  def reorganization_confirm(organization)
    scope = "organizations.reorganizations"
    offer = tag.div(class: "confirm-offer") do
      icon(:spark) + tag.div(class: "offer-text") do
        tag.strong(t("#{scope}.offer.ask", organization: organization.name)) + tag.span(t("#{scope}.offer.what"))
      end
    end
    cost = tag.p(t("#{scope}.confirm.cost_html"), class: "confirm-cost")
    { turbo_confirm: t("#{scope}.confirm.message", organization: organization.name), confirm_title: t("#{scope}.confirm.title"),
      confirm_button: t("#{scope}.confirm.button"), confirm_html: (offer + cost).to_str }
  end
end
