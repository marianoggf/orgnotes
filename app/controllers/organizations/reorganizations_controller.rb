# The assistant's proposal to tidy up an organization's cards (MAR-7), the user's own: "Proponer" (or the widget's
# button) asks for it, "Aplicar" applies the changes left on Sí, and "Descartar todo" throws it away. Neither while the
# assistant is still writing it.
class Organizations::ReorganizationsController < ApplicationController
  before_action :set_organization
  before_action :set_reorganization, only: %i[ show update destroy ]
  before_action :wait_for_the_assistant, only: %i[ update destroy ]

  def show
    @conversation = @reorganization.conversation
  end

  # What the user asked the widget for goes along, cut short like the widget's other offers.
  def create
    unless pending
      instruction = Organization::Reorganization.start(@organization, Current.user, params[:instruction].to_s.strip.first(1_000))
      Assistant::ReplyJob.perform_later(instruction)
    end
    redirect_to organization_reorganization_path(@organization)
  end

  def update
    accepted = Array(params[:accepted]).map(&:to_i)
    if @reorganization.apply(accepted)
      redirect_to @organization, notice: t(".applied", count: @reorganization.accepted.size)
    else
      redirect_to organization_reorganization_path(@organization)
    end
  end

  def destroy
    @reorganization.destroy!
    redirect_to @organization, status: :see_other
  end

  private
    def set_organization
      @organization = Organization.find_by!(slug: params[:organization_id])
    end

    def pending
      @organization.reorganizations.pending.find_by(user: Current.user)
    end

    def set_reorganization
      @reorganization = pending or redirect_to @organization
    end

    def wait_for_the_assistant
      redirect_to organization_reorganization_path(@organization) if @reorganization.busy?
    end
end
