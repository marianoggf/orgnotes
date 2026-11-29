require "test_helper"

class FaqsControllerTest < ActionDispatch::IntegrationTest
  test "the frequent questions have their page, with the avatar menu" do
    sign_in_as users(:mariano)

    get faq_url

    assert_response :success
    assert_select "h1", "Preguntas frecuentes"
    assert_select ".me-menu a.me-item[href='#{faq_path}']"
  end

  test "the frequent questions ask you to sign in first" do
    get faq_url

    assert_redirected_to new_session_url
  end
end
