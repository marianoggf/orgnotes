# The frequent questions' texts, in es.yml, can show the app's own icons where a button is named: %{undo}, %{edit}…
module FaqsHelper
  ICONS = %i[ plus more grip undo redo history spark mic attach remove info check thumbs_down faq ].freeze

  # The colour and the icon of the seeded kinds, for the made-up cards of the demos, which name their kind.
  KINDS = { "Decisiones" => [ "#b83280", :decision ], "General" => [ "#6b6b66", :info ], "Propiedades" => [ "#9c5b2e", :house ],
    "Trámites" => [ "#2c7a7b", :stamp ] }.freeze

  def demo_kind(name)
    KINDS.fetch(name)
  end

  # A question's name as the sidebar lists it, with its mark where it has one (Claude's). The video's scene of the
  # questions lists them with it too.
  def faq_label(key)
    faq_t("faqs.show.questions.#{key}.label_html", default: t("faqs.show.questions.#{key}.label"))
  end

  def faq_t(key, **options)
    t(key, **options, edit: edit_icon, claude: claude_mark, **ICONS.index_with { |name| icon(name) })
  end
end
