# Each kind says what goes in it, shown on hover wherever a kind is (decision 72). Its name can be up to 20
# characters, for "Personal de empresa". Novedades goes: what's news today isn't tomorrow, so its cards, if any, become
# General, the first kind.
class AddDescriptionToKinds < ActiveRecord::Migration[8.1]
  def up
    add_column :kinds, :description, :string, null: false, default: ""
    change_column :kinds, :name, :string, limit: 20, null: false

    execute <<~SQL
      UPDATE topics SET kind_id = (SELECT min(id) FROM kinds) WHERE kind_id IN (SELECT id FROM kinds WHERE name = 'Novedades');
      UPDATE topic_versions SET kind_id = (SELECT min(id) FROM kinds) WHERE kind_id IN (SELECT id FROM kinds WHERE name = 'Novedades');
      DELETE FROM kinds WHERE name = 'Novedades';
    SQL
  end

  def down
    change_column :kinds, :name, :string, limit: 15, null: false
    remove_column :kinds, :description
  end
end
