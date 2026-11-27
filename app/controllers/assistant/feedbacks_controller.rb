# A thumb for the assistant from under a draft's field, with its comment. The form comes back empty, saying thanks.
class Assistant::FeedbacksController < ApplicationController
  def create
    topic = Topic.where(draft: true).find(params[:topic_id])
    Assistant::Feedback.give(topic, user: Current.user, vote: params[:vote], comment: params[:comment].to_s)
    render turbo_stream: turbo_stream.replace("assistant_feedback", partial: "assistant/feedbacks/form", locals: { topic: topic, sent: true })
  end
end
