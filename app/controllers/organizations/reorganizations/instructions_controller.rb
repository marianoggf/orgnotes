# Where the field under a reorganization stands, for a page that lost its stream for a moment while the assistant
# worked, and its × (or Esc), which stops it: the same as the card form's (Topics::InstructionsController).
class Organizations::Reorganizations::InstructionsController < ApplicationController
  before_action :set_conversation

  def show
  end

  def destroy
    @conversation.stop
    @state = @conversation.state
    render :show
  end

  private
    def set_conversation
      organization = Organization.find_by!(slug: params[:organization_id])
      @reorganization = organization.reorganizations.pending.find_by!(user: Current.user)
      @conversation = @reorganization.conversation
      @state = @conversation.state
    end
end
