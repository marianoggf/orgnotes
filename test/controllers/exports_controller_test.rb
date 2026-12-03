require "test_helper"

class ExportsControllerTest < ActionDispatch::IntegrationTest
  test "anyone signed in downloads every company's cards as a CSV" do
    sign_in_as users(:ana)

    get export_url

    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_match %r{attachment; filename="affari-ferrari-\d{4}-\d{2}-\d{2}\.csv"}, response.headers["Content-Disposition"]
    assert_includes response.body, "Aldea S.A."
  end

  test "it needs a session" do
    get export_url

    assert_redirected_to new_session_url
  end
end
