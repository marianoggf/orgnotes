# "Deshacer", under the company's list: takes back the last reorganization the user applied there, every card at once,
# while none of them has changed since (MAR-7).
class Organizations::Reorganizations::UndosController < ApplicationController
  def create
    organization = Organization.find_by!(slug: params[:organization_id])
    reorganization = organization.reorganizations.applied.where(user: Current.user).order(:applied_at).last
    if reorganization&.undo
      redirect_to organization, notice: t(".undone")
    else
      redirect_to organization
    end
  end
end
