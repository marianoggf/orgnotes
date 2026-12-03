# The card's own video, the one put on it (decision 90). "Eliminarlo y hacer uno nuevo", in the video's modal, takes it
# off the card after asking: the card's page loses it, and the modal asks for a new one, from nothing.
class Topics::CardVideosController < ApplicationController
  def destroy
    topic = Topic.saved.visible_to(Current.user).find(params[:topic_id])
    block = Topic::Animation.on_card(topic)
    Topic::Animation.remove_from(topic, Current.user)

    render turbo_stream: [
      *(turbo_stream.remove_all(".card-part[data-block-id='#{block.id}']") if block),
      turbo_stream.replace("animation-body-#{topic.id}", partial: "topics/animations/body",
        locals: { topic: topic, animation: Topic::Animation.current(topic, Current.user), remaining: Topic::Animation.remaining_for(Current.user) }),
      turbo_stream.replace("animation-notices", partial: "topics/animations/notices",
        locals: { notices: Topic::Animation.notices_for(Current.user), fresh: false })
    ]
  end
end
