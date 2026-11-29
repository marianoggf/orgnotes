require "test_helper"

class WelcomesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano) }

  test "the home page welcomes you with a bubble that leads to the frequent questions and can be closed" do
    get root_url

    assert_select ".list-head .welcome", /Esto es nuevo para vos/
    assert_select ".welcome a[href=?][data-turbo-method=delete]", welcome_path(to: "faq"), text: "esta página"
    assert_select ".welcome form[action='#{welcome_path}'] button.welcome-close[aria-label=Cerrar]"
  end

  test "closing it from the × goes back home, and it doesn't come back" do
    delete welcome_url

    assert_redirected_to root_url
    assert users(:mariano).reload.welcome_closed_at?
    get root_url
    assert_select ".welcome", count: 0
  end

  test "its link closes it and opens the frequent questions" do
    delete welcome_url(to: "faq")

    assert_redirected_to faq_url
    assert users(:mariano).reload.welcome_closed_at?
  end
end
