# What a user says of a card's video, from the line at the end of its modal (decision 95). It's filed while they wait,
# as the footer's is (FeedbacksController), and kept with the card: its issue takes the card's address and a copy of
# the video. The line then says thanks or, when it couldn't be sent, shows what they wrote again.
class Topics::AnimationFeedbacksController < ApplicationController
  def create
    topic = Topic.saved.visible_to(Current.user).find(params[:topic_id])
    feedback = Current.user.feedbacks.new(comment: params[:comment].to_s, topic: topic, page: topic_url(topic), revision: Rails.configuration.x.revision)
    sent = feedback.deliver

    render turbo_stream: turbo_stream.replace("animation-feedback-#{topic.id}", partial: "topics/animations/feedback",
      locals: { topic: topic, feedback: feedback, sent: sent }), status: (sent ? :ok : :unprocessable_entity)
  end
end
