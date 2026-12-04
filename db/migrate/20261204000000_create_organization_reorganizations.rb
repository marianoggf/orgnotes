# The assistant's proposal to tidy up an organization's cards (MAR-7): the changes it proposes, which of them were
# applied, and what it takes to undo them all at once.
class CreateOrganizationReorganizations < ActiveRecord::Migration[8.1]
  def change
    create_table :organization_reorganizations do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.text :summary, default: "", null: false
      t.jsonb :proposed, default: [], null: false
      t.jsonb :accepted, default: [], null: false
      t.jsonb :order_before
      t.datetime :applied_at
      t.datetime :undone_at
      t.timestamps
    end

    add_reference :assistant_conversations, :reorganization, foreign_key: { to_table: :organization_reorganizations }
    add_reference :topic_versions, :reorganization, foreign_key: { to_table: :organization_reorganizations, on_delete: :nullify }
    add_column :topics, :deletion_suggestion, :jsonb
  end
end
