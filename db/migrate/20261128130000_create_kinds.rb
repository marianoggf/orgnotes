# A card's kind: General, Novedades, Decisiones… (decision 47), each with its colour and its icon. Every card has
# one. The cards there are become General, the kind a new card starts as, which is why it's the column's default.
class CreateKinds < ActiveRecord::Migration[8.1]
  def up
    create_table :kinds do |t|
      t.string :name, limit: 15, null: false
      t.string :color, null: false
      t.string :icon, null: false
      t.timestamps
    end
    add_index :kinds, :name, unique: true

    general = select_value(<<~SQL)
      INSERT INTO kinds (name, color, icon, created_at, updated_at) VALUES ('General', '#6b6b66', 'info', now(), now()) RETURNING id
    SQL

    add_reference :topics, :kind, null: false, default: general, foreign_key: true
    add_reference :topic_versions, :kind, foreign_key: true
  end

  def down
    remove_reference :topic_versions, :kind
    remove_reference :topics, :kind
    drop_table :kinds
  end
end
