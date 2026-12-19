# Every card the user sees, company by company, to pick by hand the one a share goes to ("Elegir yo la tarjeta",
# "Buscar"): a box over them narrows the list as it's typed, in the page.
class Shares::TopicsController < ApplicationController
  def index
    @share = Current.user.shares.find(params[:share_id])
    @organizations = Organization.alphabetically.with_attached_logo
    @topics = Topic.saved.visible_to(Current.user).ordered.includes(:kind).group_by(&:organization_id)
  end
end
