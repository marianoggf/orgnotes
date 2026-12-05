class OrganizationsController < ApplicationController
  before_action :set_organization, only: %i[ show update ]

  def index
    @organizations = Organization.alphabetically.with_attached_logo
  end

  def show
    @topics = @organization.topics.saved.visible_to(Current.user).ordered.includes(:kind, blocks: { files_attachments: :blob })
    @reorganization = @organization.reorganizations.pending.find_by(user: Current.user)
    @reorganized = @organization.reorganizations.applied.where(user: Current.user).order(:applied_at).last
    @reorganized = nil unless @reorganized&.undoable?
    record_page_view "organization", organization: @organization
  end

  # The details form, and the logo and cover: a colour, or an image (an empty one removes it). A blank name keeps
  # the one it had.
  def update
    @organization.update(organization_params.reject { |key, value| key == "name" && value.blank? })
    redirect_to @organization
  end

  private
    def set_organization
      @organization = Organization.find_by!(slug: params[:id])
    end

    def organization_params
      params.expect(organization: %i[ initials initials_colour name tagline subtitle badge logo logo_hue cover cover_hue ])
    end
end
