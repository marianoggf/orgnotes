# Three cards more a share could go to, from the assistant ("Sumarlo a una que ya existe", then "Otras 3"): asked for
# in the background, since a voice note is transcribed first, while the share's page says it's at it. The cards come
# over the page's stream. One round at a time.
class Shares::RecommendationsController < ApplicationController
  def create
    @share = Current.user.shares.find(params[:share_id])
    @share.recommend_later unless @share.recommending?
    respond_to do |format|
      format.turbo_stream { render turbo_stream: turbo_stream.replace("share", partial: "shares/share", locals: { share: @share }) }
      format.html { redirect_to @share, status: :see_other }
    end
  end
end
