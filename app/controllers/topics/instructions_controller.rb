# Where the assistant's field under the card stands, for a form that lost its stream for a moment while the card was
# locked: what came over it meanwhile is drawn again from the conversation.
class Topics::InstructionsController < ApplicationController
  def show
    @topic = Topic.where(draft: true).find(params[:topic_id])
    @conversation = @topic.conversations.find_by(user: Current.user)
    @state = @conversation&.state
  end
end
