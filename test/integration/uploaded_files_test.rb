require "test_helper"

class UploadedFilesTest < ActionDispatch::IntegrationTest
  setup do
    @photo = active_storage_blobs(:photo)
    @logo = organizations(:aldea).logo
    @logo.attach(io: file_fixture("photo.jpg").open, filename: "photo.jpg")
  end

  test "a file's link asks for the sign-in without a session" do
    get rails_blob_path(@photo)
    assert_redirected_to new_session_url

    get rails_storage_proxy_path(@photo)
    assert_redirected_to new_session_url

    get rails_storage_proxy_path(@logo.variant(:display))
    assert_redirected_to new_session_url
  end

  test "the disk's own address asks for the sign-in too" do
    sign_in_as users(:ana)
    get rails_blob_path(@photo)
    disk = response.location
    delete session_path

    get disk
    assert_redirected_to new_session_url
  end

  test "with the session waiting for the PIN a file isn't opened" do
    sign_in_as users(:ana), pin: false

    get rails_blob_path(@photo)
    assert_redirected_to new_unlock_url

    get rails_storage_proxy_path(@photo)
    assert_redirected_to new_unlock_url
  end

  test "signed in, a file opens" do
    sign_in_as users(:ana)

    get rails_blob_path(@photo)
    follow_redirect!
    assert_response :success
    assert_equal file_fixture("photo.jpg").binread, response.body
  end

  test "the proxy's copy is the browser's alone" do
    sign_in_as users(:ana)

    get rails_storage_proxy_path(@photo)
    assert_response :success
    assert_equal file_fixture("photo.jpg").binread, response.body
    assert_includes response.headers["Cache-Control"], "private"
    assert_not_includes response.headers["Cache-Control"], "public"

    get rails_storage_proxy_path(@logo.variant(:display))
    assert_response :success
    assert_includes response.headers["Cache-Control"], "private"
  end
end
