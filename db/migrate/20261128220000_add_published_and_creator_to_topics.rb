# A card can be unpublished: only its creator sees it until they press "Publicar" (decision 54). Every card there is,
# and every card made the way the app already makes them, is published; only the connector's start unpublished.
class AddPublishedAndCreatorToTopics < ActiveRecord::Migration[8.1]
  def change
    add_column :topics, :published, :boolean, default: true, null: false
    add_reference :topics, :creator, foreign_key: { to_table: :users }
  end
end
