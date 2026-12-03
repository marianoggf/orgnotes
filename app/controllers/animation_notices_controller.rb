# The notice of the cards' videos, at the foot of every page (decision 89): it follows the user while a video is made
# and tells them how it ended. While one is made the page asks whether anything changed (index), in case the news never
# came; × closes the notice of one that ended (destroy).
class AnimationNoticesController < ApplicationController
  # Nothing while the notice is as the page has it (`state`); the notice as it is now once it isn't.
  def index
    notices = Topic::Animation.notices_for(Current.user)
    if params[:state] == Topic::Animation.state_of(notices)
      head :no_content
    else
      render_notices notices, fresh: true
    end
  end

  def destroy
    Current.user.topic_animations.find(params[:id]).seen
    render_notices Topic::Animation.notices_for(Current.user)
  end

  private
    def render_notices(notices, fresh: false)
      render turbo_stream: turbo_stream.replace("animation-notices", partial: "topics/animations/notices", locals: { notices: notices, fresh: fresh })
    end
end
