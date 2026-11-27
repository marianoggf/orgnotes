class OrganizationsController < ApplicationController
  def index
    @organizations = Organization.alphabetically
  end
end
