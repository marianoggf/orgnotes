# The frequent questions' texts, in es.yml, can show the app's own icons where a button is named: %{undo}, %{edit}…
module FaqsHelper
  ICONS = %i[ plus grip undo redo save history spark mic remove info check thumbs_down faq ].freeze

  def faq_t(key, **options)
    t(key, **options, edit: edit_icon, **ICONS.index_with { |name| icon(name) })
  end
end
