require "test_helper"

class WelcomesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano) }

  test "the home page welcomes you with a bubble that asks you to watch an intro and can be closed" do
    get root_url

    assert_select ".list-head .welcome[data-bubble=ask] p", "Esto es nuevo para vos y sé que por ahí la tecnología no es lo tuyo. ¿Por qué no mirás una intro primero?"
    assert_select ".welcome[data-bubble=ask] p a", count: 0
    assert_select ".welcome form[action='#{welcome_path}'] button.welcome-close[aria-label=Cerrar]"
  end

  test "you answer from two bubbles out of your own circle: yes is the link, no is the ×" do
    get root_url

    assert_select ".welcome-reply .me-av", count: 2, text: "MG"
    assert_select ".welcome-reply a.welcome-say[href=?][data-turbo-method=delete]", welcome_path(to: "faq"), text: "Dale, vamos a verlo"
    assert_select ".welcome-reply form[action='#{welcome_path}'][data-action='welcome#close'] button.welcome-say", "No se me cantan las pelotas"
  end

  test "the sun that brings it and what it says after the ×, the tease with no × and the pointing with one, are on the page" do
    get root_url

    assert_select ".list-head[data-controller=welcome][data-welcome-faq-value='#{faq_path}']"
    assert_select ".cordillera .sun-buddy[data-welcome-target=sun] .sun-buddy-features .sun-buddy-glasses"
    assert_select ".cordillera .sun-buddy .sun-buddy-ring + .sun-buddy-face"
    assert_select ".welcome[data-bubble=tease]", /cabeza de termo/
    assert_select ".welcome[data-bubble=point][data-welcome-target=point]", /se te llene el culo de preguntas/
    assert_select ".welcome[data-bubble=tease] button", count: 0
    assert_select ".welcome[data-bubble=point] button.welcome-close[data-action='welcome#goBack']"
  end

  test "once it's closed, the sky is the usual one" do
    users(:mariano).update!(welcome_closed_at: Time.current)
    get root_url

    assert_select ".list-head[data-controller]", count: 0
    assert_select ".sun-buddy", count: 0
  end

  test "the home page's script closes it in the background, without leaving the page" do
    delete welcome_url, as: :json

    assert_response :no_content
    assert users(:mariano).reload.welcome_closed_at?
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

  test "the development panel opens the welcome again, to watch the sun's intro once more; nobody else can" do
    users(:mariano).update!(welcome_closed_at: Time.current)

    post welcome_url
    assert_redirected_to root_url
    assert_nil users(:mariano).reload.welcome_closed_at
    get root_url
    assert_select ".list-head[data-controller=welcome]"

    sign_in_as users(:ana)
    post welcome_url
    assert_response :not_found
  end
end
