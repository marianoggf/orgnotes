# The bell beside the avatar (decision 116). Opening it loads the list of what the others did (show), each day under
# its own heading, what came since it was last opened marked; once it's shown, it's read (update).
class NewsController < ApplicationController
  def show
    @news = Topic::Activity.news_for(Current.user)
  end

  def update
    Current.user.update!(news_read_at: Time.current)
    head :no_content
  end
end
