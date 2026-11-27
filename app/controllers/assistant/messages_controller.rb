# What the user says to the assistant (or the file it asked for). The message is stored and Claude's reply is
# queued; the reply reaches the page over Turbo Streams.
class Assistant::MessagesController < ApplicationController
  def create
    @conversation = find_or_start_conversation
    if @message = @conversation.ask(params[:text], file: params[:file].presence)
      Assistant::ReplyJob.perform_later(@message)
    else
      head :no_content
    end
  end

  private
    # A draft has one conversation per user; on an organization's page each visit starts a new one.
    def find_or_start_conversation
      if params[:topic_id].present?
        topic = Topic.where(draft: true).find(params[:topic_id])
        topic.conversations.find_or_create_by!(user: Current.user, organization: topic.organization)
      elsif params[:conversation_id].present?
        Current.user.conversations.where(topic: nil).find(params[:conversation_id])
      else
        Current.user.conversations.create!(organization: Organization.find_by!(slug: params[:organization_id]))
      end
    end
end
