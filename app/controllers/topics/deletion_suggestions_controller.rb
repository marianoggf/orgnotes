# The × on the notice a reorganization left on a card (MAR-7): it goes, and the card stays as it is.
class Topics::DeletionSuggestionsController < ApplicationController
  def destroy
    topic = Topic.saved.visible_to(Current.user).find(params[:topic_id])
    topic.update_columns(deletion_suggestion: nil)
    redirect_to topic, status: :see_other
  end
end
