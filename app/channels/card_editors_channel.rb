# Who else has a card's form open, and which part of it they're writing in (decision 129). Each browser tab with the form
# open says it's there when it opens and every so often after, and says which part it writes in as it's typed; the
# others show its avatar in the top row, and that part greyed out while it writes. When the tab goes, Action Cable
# knows, and says so for it. Nothing is kept: a tab that opens later hears from the others as they answer its hello.
class CardEditorsChannel < ApplicationCable::Channel
  def subscribed
    @topic = Topic.where(draft: true).find_by(id: params[:topic_id])
    return reject unless @topic&.visible_to?(current_user)

    stream_for @topic
  end

  def here
    tell "here"
  end

  def typing(data)
    tell "typing", part: data["part"].to_s
  end

  def unsubscribed
    tell "left" if @topic
  end

  private
    def tell(event, **data)
      self.class.broadcast_to @topic, event: event, tab: params[:tab].to_s, user: current_user.id, name: current_user.name,
        avatar: ApplicationController.render(partial: "topics/editor", locals: { user: current_user }), **data
    end
end
