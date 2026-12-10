# Where Claude sends a file for a card (decision 123): a PUT of the file itself to a link request_file_upload gave it.
# The link is the permission, good for a while and for one file (MCP::Upload), so there's no token to check and no
# cookie: Claude sends it from a shell, which has neither. The answer is a line for Claude to read.
class MCP::UploadsController < ActionController::API
  HOW = "Send the file itself as the request's body: curl -sS -T \"/path/to/the/file\" \"<link>\".".freeze

  def update
    if request.media_type == "multipart/form-data"
      render plain: "The file came inside a form, so it wasn't taken. #{HOW}", status: :unsupported_media_type
    elsif (blob = MCP::Upload.receive(request.path_parameters[:id], request.body))
      render plain: "Uploaded \"#{blob.filename}\" (#{ActiveSupport::NumberHelper.number_to_human_size(blob.byte_size)}). Once every file is up, call attach_files."
    else
      render plain: "This link isn't valid or ran out. Ask for a new one with request_file_upload.", status: :not_found
    end
  rescue MCP::Upload::Used
    render plain: "This link already took its file. Ask for a new one with request_file_upload to send another.", status: :conflict
  rescue MCP::Upload::Empty
    render plain: "No file came with the request. #{HOW}", status: :unprocessable_entity
  end

  private
    # The body is the file, whatever type the request says it is: it's never read as params, which a file isn't.
    def process_action(*)
      request.request_parameters = {}
      super
    end
end
