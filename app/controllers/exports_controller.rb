class ExportsController < ApplicationController
  def show
    export = Organization::Export.new(Current.user)
    send_data export.to_csv, filename: export.filename, type: "text/csv; charset=utf-8"
  end
end
