require "test_helper"

class WelcomesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano) }

  test "the home page welcomes you with a bubble that asks you to watch an intro, with no ×" do
    get root_url

    assert_select ".list-head .welcome[data-bubble=ask] p", "Hola 👋 Veo que esta es la primera vez que ingresás a Affari Ferrari ❤️¿Por qué no mirás una intro primero?"
    assert_select ".welcome[data-bubble=ask] p br", 1
    assert_select ".welcome[data-bubble=think]", count: 0
    assert_select ".welcome[data-bubble=ask] p a", count: 0
    assert_select ".welcome[data-bubble=ask] > form", count: 0
  end

  test "you answer from two bubbles out of your own circle: yes is the link, later closes it" do
    get root_url

    assert_select ".welcome[data-bubble=ask] .welcome-reply .me-av", count: 2, text: "MG"
    assert_select ".welcome-reply a.welcome-say[href=?][data-turbo-method=delete]", welcome_path(to: "faq"), text: "¡Dale, vamos a verlo! 💪"
    assert_select ".welcome-reply form[action='#{welcome_path}'][data-action='welcome#close'][data-welcome-path-param=later] button.welcome-say", "¡Gracias! ❤️ Pero quizá luego."
    assert_select ".welcome-say", text: "🤌 ¿Bah? No se me cantan las pelotas.", count: 0
  end

  test "after later the sun is fine with it, points at the frequent questions, and you can only thank it" do
    get root_url

    assert_select ".welcome[data-bubble=tease] p", count: 1, text: "¡No hay problema!"
    assert_select ".welcome[data-bubble=point] p", count: 1, text: "Cuando tengas dudas sobre la app, hacé click acá."
    assert_select ".welcome[data-bubble=point] .welcome-say", count: 1, text: "Ok, entendido. ¡Muchas gracias! ❤️"
    assert_select ".welcome[data-bubble=point] .welcome-say", text: "¡Tomátelas! 🖕 Sol puto, sol tonto.", count: 0
  end

  test "the sun that brings it, and what it says and does after an answer, are on the page" do
    get root_url

    assert_select ".list-head[data-controller=welcome][data-welcome-faq-value='#{faq_path}']"
    assert_select ".cordillera .sun-buddy[data-welcome-target=sun] .sun-buddy-features .sun-buddy-glasses"
    assert_select ".cordillera .sun-buddy .sun-buddy-ring + .sun-buddy-face"
    assert_select ".welcome[data-bubble=point][data-welcome-target=point]"
    assert_select ".welcome[data-bubble=tease] button", count: 0
    assert_select ".welcome button[aria-label=Cerrar]", count: 0
    assert_select ".welcome[data-bubble=say][data-welcome-target=say] p"
    assert_select ".sun-buddy-eyes + .sun-buddy-happy"
    assert_select ".sun-buddy-arms .sun-buddy-arm-low .sun-buddy-finger"
    assert_select ".sun-buddy-arms .sun-buddy-arm-top .sun-buddy-arm-top-raise .sun-buddy-finger"
    assert_select ".sun-buddy-hug .sun-buddy-hug-right + .sun-buddy-hug-left"
    assert_select "#welcome-sky .sun-buddy-mountain", 2
  end

  test "you thank it for pointing, and it hugs you and says its line back" do
    get root_url

    thanks = css_select(".welcome[data-bubble=point] .welcome-reply button.welcome-say[data-action='welcome#answer']").sole
    assert_equal "Ok, entendido. ¡Muchas gracias! ❤️", thanks.text
    assert_equal [ "¡De nada! ¡Ojalá la app les sea útil!" ], JSON.parse(thanks["data-welcome-lines-param"])
    assert_equal "hug", thanks["data-welcome-mood-param"]
  end

  test "Mauricio also has No se me cantan, the harsh path, where he can tell it Tomatelas and it says more" do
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
    assert_select ".welcome-say", text: "🤌 ¿Bah? No se me cantan las pelotas.", count: 0
    assert_select ".welcome-say", text: "¡Tomátelas! 🖕 Sol puto, sol tonto.", count: 0
  end

  private
    def assert_hunter_lines
      assert_select ".welcome[data-bubble=think][data-welcome-target=think] p", "¡Mamita! ¡Qué cara de pelotudo!"
      assert_select ".welcome[data-bubble=ask] p", /\AVeo que es la primera vez que entrás a la app, y por la caripela .* algo entiendas 😃\z/
      assert_select ".welcome[data-bubble=ask] .welcome-say", 3
      assert_select ".welcome[data-bubble=ask] form[data-welcome-path-param=no] button.welcome-say", "🤌 ¿Bah? No se me cantan las pelotas."
      assert_select ".welcome[data-bubble=tease] p[data-path=no]", "¿Sos medio cabeza de termo, ah?"
      assert_select ".welcome[data-bubble=tease] p[data-path=later]", "¡No hay problema!"
      assert_select ".welcome[data-bubble=point] p[data-path=no]", "Cuando se te llene el culo de preguntas 🙄, hacé click acá en “Preguntas frecuentes”... Boludito 🤣"
      assert_select ".welcome[data-bubble=point] .welcome-reply[data-path=later] .welcome-say", "Ok, entendido. ¡Muchas gracias! ❤️"
      thanks = css_select(".welcome[data-bubble=point] .welcome-reply[data-path=no] .welcome-say").first
      assert_equal "Ok, dale 🙂 ¡Muchas gracias por el aviso!", thanks.text
      assert_equal "hug", thanks["data-welcome-mood-param"]
      assert_select ".welcome[data-bubble=point] p[data-path=later]", "Cuando tengas dudas sobre la app, hacé click acá."
      rude = css_select(".welcome[data-bubble=point] .welcome-reply[data-path=no] .welcome-say").last
      assert_equal "¡Tomátelas! 🖕 Sol puto, sol tonto.", rude.text
      assert_equal [ "¡Andá a tomar la chechona!", "Rubio cara de pichula granosa" ], JSON.parse(rude["data-welcome-lines-param"])
      assert_equal "Prófugo del ácido fólico", rude["data-welcome-leaving-param"]
      assert_equal "Si te veo en la calle, te volvés silla de ruedas.", rude["data-welcome-home-param"]
      assert_equal "finger", rude["data-welcome-mood-param"]
    end
end
