# The frequent questions' texts, in es.yml, can show the app's own icons where a button is named: %{undo}, %{edit}…
module FaqsHelper
  ICONS = %i[ plus grip undo redo save history spark mic attach remove info check thumbs_down faq ].freeze

  # The colour and the icon of the seeded kinds, for the made-up cards of the demos, which name their kind.
  KINDS = { "Decisiones" => [ "#b83280", :decision ], "General" => [ "#6b6b66", :info ], "Propiedades" => [ "#9c5b2e", :house ],
    "Trámites" => [ "#2c7a7b", :stamp ] }.freeze

  def demo_kind(name)
    KINDS.fetch(name)
  end

  def faq_t(key, **options)
    t(key, **options, edit: edit_icon, claude: claude_mark, **ICONS.index_with { |name| icon(name) })
  end
end
