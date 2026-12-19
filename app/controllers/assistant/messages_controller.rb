# What the user says to the assistant, with the file it asked for or the files attached in the field, and those the
# widget offered along with the card or a phone shared (decision 134), whose audios are transcribed unless the box
# over the field was unticked. The message is stored and Claude's reply is queued; the reply reaches the page
# over Turbo Streams.
class Assistant::MessagesController < ApplicationController
  def create
    @conversation = find_or_start_conversation
    files = Array(params[:files]).compact_blank + Assistant::Message.offered_files(params[:file_ids])
    if @message = @conversation.ask(params[:text], file: params[:file].presence, files: files, transcribe: params[:transcribe] != "0")
      Assistant::ReplyJob.perform_later(@message)
    else
      head :no_content
    end
  end


  private
    # A draft has one conversation per user, the field's; the widget starts a new one on each visit, about an
    # organization or, on the frequent questions, about the app.
    def find_or_start_conversation
      if params[:topic_id].present?
        topic = Topic.where(draft: true).find(params[:topic_id])
        topic.conversations.find_or_create_by!(user: Current.user, organization: topic.organization)
      elsif params[:reorganization_id].present?
        Organization::Reorganization.pending.where(user: Current.user).find(params[:reorganization_id]).conversation
      elsif params[:conversation_id].present?
        Current.user.conversations.where(topic: nil).find(params[:conversation_id])
      elsif params[:faq].present?
        Current.user.conversations.create!
      else
        Current.user.conversations.create!(organization: Organization.find_by!(slug: params[:organization_id]))
      end
    end
end
