# What the user says to the assistant (or the file it asked for). The message is stored and Claude's reply is
# queued; the reply reaches the page over Turbo Streams. Destroying an instruction from the card's field is its
# Descartar: the card goes back as it was before it.
class Assistant::MessagesController < ApplicationController
  def create
    @conversation = find_or_start_conversation
    if @message = @conversation.ask(params[:text], file: params[:file].presence, open_topic: open_topic)
      Assistant::ReplyJob.perform_later(@message)
    else
      head :no_content
    end
  end

  def destroy
    instruction = Assistant::Message.where(conversation: Current.user.conversations.where.not(topic: nil)).find(params[:id])
    @conversation = instruction.conversation
    @conversation.discard(instruction)
    @topic = @conversation.draft
  end

  private
    # A draft has one conversation per user, the field's; the widget starts a new one on each visit.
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

    # The card whose page the question comes from.
    def open_topic
      @conversation.organization.topics.saved.find_by(id: params[:open_topic_id]) if params[:open_topic_id].present?
    end
end
