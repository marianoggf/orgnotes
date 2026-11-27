class AddApiCallToAssistantMessages < ActiveRecord::Migration[8.1]
  def change
    add_column :assistant_messages, :api_call, :jsonb
  end
end
