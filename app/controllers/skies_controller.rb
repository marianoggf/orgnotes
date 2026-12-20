# The development panel's sky (decision 101): the part of the day its buttons pick, or Christmas, kept in the session until "Ahora"
# takes it back to the clock. The page loads anew, since the landscape is permanent. Only routed on a local machine.
class SkiesController < ApplicationController
  before_action { head :not_found unless dev_panel? }

  def update
    session[:sky] = params[:part].presence_in(Sky::PICKS)
    redirect_back_or_to root_path
  end
end
