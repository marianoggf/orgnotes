# Where the assistant's field under the card stands, for a form that lost its stream for a moment while the card was
# locked: what came over it meanwhile is drawn again from the conversation. Destroying it is the field's × (or Esc)
# while the assistant works: it stops, and the field says so the same way.
class Topics::InstructionsController < ApplicationController
  before_action :set_conversation

  def show
  end

  def destroy
    @conversation&.stop
    @state = @conversation&.state
    render :show
  end

  private
    def set_conversation
      @topic = Topic.where(draft: true).find(params[:topic_id])
      @conversation = @topic.conversations.find_by(user: Current.user)
      @state = @conversation&.state
    end
end
