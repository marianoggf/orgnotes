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

    assert_select ".welcome[data-bubble=ask] .welcome-reply .me-av", count: 2, text: "MG"
    assert_select ".welcome-reply a.welcome-say[href=?][data-turbo-method=delete]", welcome_path(to: "faq"), text: "Dale, vamos a verlo"
    assert_select ".welcome-reply form[action='#{welcome_path}'][data-action='welcome#close'] button.welcome-say", "No se me cantan las pelotas"
  end

  test "the sun that brings it and what it says after the ×, the tease and the pointing with no ×, are on the page" do
    get root_url

    assert_select ".list-head[data-controller=welcome][data-welcome-faq-value='#{faq_path}']"
    assert_select ".cordillera .sun-buddy[data-welcome-target=sun] .sun-buddy-features .sun-buddy-glasses"
    assert_select ".cordillera .sun-buddy .sun-buddy-ring + .sun-buddy-face"
    assert_select ".welcome[data-bubble=tease]", /cabeza de termo/
    assert_select ".welcome[data-bubble=point][data-welcome-target=point]", /se te llene el culo de preguntas/
    assert_select ".welcome[data-bubble=tease] button", count: 0
    assert_select ".welcome[data-bubble=point] .welcome-close", count: 0
    assert_select ".welcome[data-bubble=say][data-welcome-target=say] p"
    assert_select ".sun-buddy-eyes + .sun-buddy-happy"
    assert_select ".sun-buddy-arms .sun-buddy-arm-low .sun-buddy-finger"
    assert_select ".sun-buddy-hug .sun-buddy-hug-right + .sun-buddy-hug-left"
    assert_select "#welcome-sky .sun-buddy-mountain", 2
  end

  test "you answer its pointing from two more bubbles of your own, and it says its line back to each" do
    get root_url

    thanks, rude = css_select(".welcome[data-bubble=point] .welcome-reply button.welcome-say[data-action='welcome#answer']")
    assert_equal "Ok, entendido. Muchas gracias!", thanks.text
    assert_equal [ "De nada! Ojalá la app les sea útil!" ], JSON.parse(thanks["data-welcome-lines-param"])
    assert_equal "hug", thanks["data-welcome-mood-param"]
    assert_equal "Tomatelas, sol. Gil", rude.text
    assert_equal [ "Anda a tomar la chechona!" ], JSON.parse(rude["data-welcome-lines-param"])
    assert_equal "away", rude["data-welcome-mood-param"]
    assert_nil rude["data-welcome-leaving-param"]
    assert_nil rude["data-welcome-home-param"]
  end

  test "to Mauricio it says more, one more on the way back and one once home" do
    sign_in_as User.create!(email: ApplicationHelper::CONDOR_HUNTER, name: "Mauricio", pin: "7391")
    get root_url

    assert_hunter_lines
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

  test "the development panel plays it as Mauricio gets it, until it's played again as anyone's" do
    post welcome_url(as: "hunter")
    get root_url
    assert_hunter_lines

    post welcome_url
    get root_url
    rude = css_select(".welcome[data-bubble=point] .welcome-say").last
    assert_equal [ "Anda a tomar la chechona!" ], JSON.parse(rude["data-welcome-lines-param"])
  end

  private
    def assert_hunter_lines
      rude = css_select(".welcome[data-bubble=point] .welcome-say").last
      assert_equal [ "Anda a tomar la chechona!", "Rubio cara de pichula granosa" ], JSON.parse(rude["data-welcome-lines-param"])
      assert_equal "Prófugo del ácido fólico", rude["data-welcome-leaving-param"]
      assert_equal "Si te veo en la calle, te volvés silla de ruedas.", rude["data-welcome-home-param"]
      assert_equal "finger", rude["data-welcome-mood-param"]
    end
end
