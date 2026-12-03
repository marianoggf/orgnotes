class ExportsController < ApplicationController
  def show
    export = Organization::Export.new(Current.user, files: params[:files].present?)
    send_data export.data, filename: export.filename, type: export.content_type
  end
end
