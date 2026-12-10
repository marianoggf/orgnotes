require "test_helper"

class MCP::UploadsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @blob = MCP::Upload.start(user: users(:mariano), topic: topics(:people), name: "Acta de asamblea.pdf")
    @link = mcp_upload_url(MCP::Upload.token(@blob))
  end

  def send_file(link = @link, body: file_fixture("acta.pdf").binread, headers: {})
    put link, params: body, headers: headers
  end

  test "a file sent to its link is stored, with no session and no token, under the name it was asked for" do
    send_file

    assert_response :success
    assert_equal "Uploaded \"Acta de asamblea.pdf\" (#{ActiveSupport::NumberHelper.number_to_human_size(file_fixture("acta.pdf").size)}). Once every file is up, call attach_files.", response.body
    assert_equal [ "application/pdf", file_fixture("acta.pdf").size ], @blob.reload.then { |blob| [ blob.content_type, blob.byte_size ] }
    assert_equal file_fixture("acta.pdf").binread, @blob.download
    assert_not @blob.attachments.exists?, "it's on no card until attach_files"
  end

  test "it takes the file whatever type the request says it is" do
    send_file headers: { "Content-Type" => "application/x-www-form-urlencoded" }

    assert_response :success
    assert_equal file_fixture("acta.pdf").binread, @blob.reload.download
  end

  test "a link takes one file" do
    send_file
    send_file body: file_fixture("photo.jpg").binread

    assert_response :conflict
    assert_match "already took its file", response.body
    assert_equal "application/pdf", @blob.reload.content_type
  end

  test "a link that ran out, or isn't one, takes nothing" do
    travel MCP::Upload::LINK_LASTS + 1.minute do
      send_file
    end
    assert_response :not_found
    assert_match "isn't valid or ran out", response.body

    send_file mcp_upload_url("nada")
    assert_response :not_found
    send_file mcp_upload_url(@blob.signed_id)
    assert_response :not_found, "a file's own address in the app isn't a link to send it to"
    assert_equal 0, @blob.reload.byte_size
  end

  test "a request with no file, or with the file inside a form, says how to send it" do
    send_file body: ""
    assert_response :unprocessable_entity
    assert_match "curl -sS -T", response.body

    put @link, params: { file: fixture_file_upload("acta.pdf", "application/pdf") }
    assert_response :unsupported_media_type
    assert_match "curl -sS -T", response.body
    assert_equal 0, @blob.reload.byte_size
  end
end
