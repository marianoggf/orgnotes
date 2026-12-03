# "Hacer un video", on a card's page (decision 87), a beta: the modal asks for a video (create), or a change to the one it
# shows, which is a new video based on it; the video, once ready, goes on the card (update), or is put aside to start
# again (destroy). Each video asked for is one of the user's Topic::Animation::PER_MONTH.
class Topics::AnimationsController < ApplicationController
  before_action :set_animation, only: %i[ update destroy ]
  before_action :set_topic

  def create
    based_on = @topic.animations.where(user: Current.user).ready.find_by(id: params[:based_on_id]) if params[:based_on_id]
    if Topic::Animation.remaining_for(Current.user).positive? && !Topic::Animation.current(@topic, Current.user)&.working?
      Topic::Animation.current(@topic, Current.user)&.discarded!
      animation = @topic.animations.create!(user: Current.user, based_on: based_on, instructions: params[:instructions].to_s)
      Topic::AnimationJob.perform_later(animation)
    end
    render_body
  end

  def update
    @animation.accept if @animation.ready?
    redirect_to @topic
  end

  def destroy
    @animation.discarded! unless @animation.working?
    render_body
  end

  private
    def set_animation
      @animation = Current.user.topic_animations.find(params[:id])
    end

    def set_topic
      @topic = Topic.saved.visible_to(Current.user).find(@animation&.topic_id || params[:topic_id])
    end

    def render_body
      render turbo_stream: turbo_stream.replace("animation-body", partial: "topics/animations/body",
        locals: { topic: @topic, animation: Topic::Animation.current(@topic, Current.user), remaining: Topic::Animation.remaining_for(Current.user) })
    end
end
