# A proposal is a draft copy of a saved card that the assistant writes its improvements on, shown beside the card.
class AddProposalToTopics < ActiveRecord::Migration[8.1]
  def change
    add_column :topics, :proposal, :boolean, default: false, null: false
  end
end
