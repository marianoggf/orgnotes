# The box over an organization's cards: what the user sends goes to Claude, and the cards it picks come back as a
# Turbo Stream that takes the list's place.
class SearchesController < ApplicationController
  def create
    @search = Organization::Search.new(Organization.find_by!(slug: params[:organization_id]), params[:query], user: Current.user)
  end
end
