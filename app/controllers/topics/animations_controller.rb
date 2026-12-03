# "Hacer un video", on a card's page (decision 87), a beta: the modal asks for a video (create), or a change to the one it
# shows, which is a new video based on it; the video, once ready, goes on the card (update), or is put aside to start
# again (destroy). Each video asked for is one of the user's Topic::Animation::PER_MONTH. While one is made the modal
# asks how it's going (show), in case the news of it never came. Every answer also draws the notice at the foot of the
# page again (decision 89), which can ask for a video too: the one that failed, again.
class Topics::AnimationsController < ApplicationController
  before_action :set_animation, only: %i[ show update destroy ]
  before_action :set_topic

  # Nothing while it's still being made; once it isn't, or its time is up, the modal as it is now.
  def show
    Topic::Animation.current(@topic, Current.user)&.working? ? head(:no_content) : render_body(fresh: true)
  end

  def create
    based_on = @topic.animations.where(user: Current.user).ready.find_by(id: params[:based_on_id]) if params[:based_on_id]
    Topic::Animation.ask(@topic, Current.user, instructions: params[:instructions].to_s, based_on: based_on)
    render_body fresh: true
  end

  def update
    @animation.accept
    redirect_to @topic
  end

  def destroy
    @animation.put_aside
    render_body
  end

  private
    def set_animation
      @animation = Current.user.topic_animations.find(params[:id])
    end

    def set_topic
      @topic = Topic.saved.visible_to(Current.user).find(@animation&.topic_id || params[:topic_id])
    end

    # The card's modal, which is on its page alone, and the notice, which is on every page. `fresh` when the notice
    # has news.
    def render_body(fresh: false)
      render turbo_stream: [
        turbo_stream.replace("animation-body-#{@topic.id}", partial: "topics/animations/body",
          locals: { topic: @topic, animation: Topic::Animation.current(@topic, Current.user), remaining: Topic::Animation.remaining_for(Current.user) }),
        turbo_stream.replace("animation-notices", partial: "topics/animations/notices",
          locals: { notices: Topic::Animation.notices_for(Current.user), fresh: fresh })
      ]
    end
end
