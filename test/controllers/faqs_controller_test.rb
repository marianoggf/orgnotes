require "test_helper"

class FaqsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  test "the frequent questions have their page, with the avatar menu" do
    sign_in_as users(:mariano)

    get faq_url

    assert_response :success
    assert_select ".faq > .app-title", "Affari Ferrari"
    assert_select ".faq > .app-title + h1", "Preguntas frecuentes"
    assert_select ".me-menu a.me-item[href='#{faq_path}']"
  end

  test "the avatar menu offers to download the app, hidden until a phone's browser offers to install it" do
    sign_in_as users(:mariano)

    get faq_url

    assert_select ".me-menu a.me-item[href='#{faq_path}'] + button.me-item[hidden][data-install-target='item']", "Descargar la app" do
      assert_select "[data-action='menu#close install#prompt']"
      assert_select "svg.t-ico"
    end
    assert_select ".me-menu button[data-install-target='item'] + button[data-modal-id-param='export-modal']"
  end

  test "the avatar menu offers to download everything, through a modal that says what the file holds" do
    sign_in_as users(:mariano)

    get faq_url

    assert_select ".me-menu button.me-item[data-modal-id-param='export-modal']", "Descargar todo"
    assert_select ".me-menu a[href='#{export_path}']", false
    assert_select "dialog#export-modal" do
      assert_select ".modal-title", "Descargar todo"
      assert_select ".modal-body p", /CSV/
      assert_select ".modal-foot button[data-action='modal#close']", "Cancelar"
      assert_select "form[action='#{export_path}'][method=get][data-turbo='false'] .modal-foot button.btn.primary", "Descargar"
    end
  end

  test "the page opens on the welcome, with every question listed and its answer hidden in the page" do
    sign_in_as users(:mariano)

    get faq_url

    assert_select ".faq-side a.faq-link.on[href='#bienvenida']", "Bienvenida"
    assert_select ".faq-panel.on[data-id='bienvenida'] .greeting"
    assert_select ".faq-side a.faq-link", 10
    questions = {
      "cards" => [ "Tarjetas", "¿Qué es una tarjeta?" ],
      "search" => [ "Buscar", "¿Cómo encuentro algo dentro de una empresa?" ],
      "drafts" => [ "Borradores", "¿Quién ve una tarjeta mientras la escribo?" ],
      "recover" => [ "Recuperar cambios", "Borré o cambié algo sin querer, ¿lo puedo recuperar?" ],
      "widget" => [ "Preguntarle al asistente", "¿Le puedo preguntar algo al asistente sobre una empresa?" ],
      "assistant" => [ "El asistente escribe", "¿Puede el asistente escribir en una tarjeta por mí?" ],
      "claude" => [ "Usar desde Claude", "¿Puedo usar la app desde Claude?" ],
      "privacy" => [ "Privacidad y seguridad", "¿Quién puede ver todo esto? ¿Es seguro?" ],
      "feedback" => [ "Feedback", "¿Cómo le hago llegar algo a Mariano?" ]
    }
    assert_equal [ "Bienvenida", *questions.values.map(&:first) ], css_select(".faq-side a.faq-link").map { |link| link.text.squish },
      "the sidebar names each question shortly, from the basics to the assistant, the data's safety and what to tell Mariano"
    questions.each do |key, (label, question)|
      assert_equal label, css_select(".faq-side a.faq-link[href='##{key}']").sole.text.squish
      assert_includes css_select(".faq-panel:not(.on)[data-id='#{key}'] h2").map { |h2| h2.text.squish }, question
    end
    assert_select ".faq-panel[data-id='recover'] .faq-tip", 0, "to users a deleted card is gone, so the answer offers no way back for one"
    assert_select ".faq-panel[data-id='assistant'] .faq-answer", /todas las noches se hace una copia de seguridad/
    assert_select ".faq-panel[data-id='drafts'] .faq-answer", /Guardada 16:24 · Borrador/
    assert_select ".faq-panel[data-id='drafts'] .faq-btn-round svg.t-ico"
  end

  test "the answers name the app's buttons with their own icons, and its keys as keys" do
    sign_in_as users(:mariano)

    get faq_url

    assert_select ".faq-panel[data-id='recover'] .faq-btn", text: "Deshacer" do
      assert_select "svg.t-ico"
    end
    assert_select ".faq-panel[data-id='cards'] .faq-steps li", 4
    assert_select ".faq-panel[data-id='cards'] .faq-news b", "Buena noticia: la tarjeta se guarda sola."
    assert_select ".faq-panel[data-id='assistant'] .faq-field", "Decime qué agregar o cambiar"
    assert_select ".faq-panel[data-id='search'] kbd", "Enter"
    assert_select ".faq-answer", text: /%\{/, count: 0
  end

  test "who can see it all lists the security measures, each with a check" do
    sign_in_as users(:mariano)

    get faq_url

    assert_select ".faq-panel[data-id='privacy']" do
      assert_select ".faq-checks li", I18n.t("faqs.show.questions.privacy.measures").size
      assert_select ".faq-checks li .faq-check svg", I18n.t("faqs.show.questions.privacy.measures").size
      assert_select ".faq-checks li b", "Archivos protegidos por la misma sesión."
      accounts = Rails.application.config.x.allowed_emails.map { |email| email.delete_suffix("@gmail.com") }
      assert_select ".faq-checks li", text: "Cuatro cuentas, ninguna más.La app solo acepta #{accounts.size} emails de Google: " \
        "#{accounts[..-2].join(", ")} y #{accounts.last}.", count: 1
      assert_select ".faq-demo-contanos, .faq-demo-thumbs", false
    end
  end

  test "writing to Mariano, last in the list, says the app just started and plays sending an idea and the thumbs" do
    sign_in_as users(:mariano)

    get faq_url

    assert_select ".faq-side .faq-link:last-child", "Feedback"
    assert_select ".faq-panel[data-id='feedback']" do
      assert_select ".faq-lead", /recién arranca: le faltan un montón de cosas/
      assert_select ".faq-lead + p", /lo que quieren que agregue o que saque/
      assert_select ".faq-note", /Mándenlo desde Contanos, al pie de cada página/
      assert_select ".faq-demo-contanos + .faq-note", "o con los pulgares cuando les contesta el asistente."
      assert_select ".faq-demo-thumbs ~ .faq-note", "Me llega solo a mí, y lo leo todo."
      assert_select ".faq-note:last-child", "O mandame un WhatsApp, pero si me lo mandás por la app mejor."
      assert_select ".faq-demo-contanos[aria-hidden='true']" do
        assert_select ".faq-demo-foot .site-foot-link", "Contanos"
        assert_select ".modal-title", "Enviar una idea o un problema"
        assert_select ".faq-demo-ask", "Estaría bueno poder ordenar las tarjetas por fecha"
        assert_select ".feedback-thanks h3", "¡Gracias!"
      end
      assert_select ".faq-demo-thumbs[aria-hidden='true']" do
        assert_select ".faq-demo-vote-up svg"
        assert_select ".faq-demo-vote-down svg"
        assert_select ".faq-demo-card-up .faq-demo-placeholder", "¿Qué te gustó?"
        assert_select ".faq-demo-card-down .faq-demo-placeholder", "¿Qué esperabas que hiciera?"
        assert_select ".faq-demo-q", /Gracias, lo voy a tener en cuenta/
      end
    end
  end

  test "what a card is shows every kind and every part a card can have" do
    sign_in_as users(:mariano)

    get faq_url

    assert_select ".faq-panel[data-id='cards']" do
      assert_select ".faq-kinds .kind-pill", Kind.count
      assert_select ".faq-kinds .kind-pill", /\AGeneral/
      assert_select ".faq-kinds .kind-pill > .kind-tip", kinds(:general).description
      assert_select ".faq-parts li", Block::TYPES.size
      assert_select ".faq-parts li b", "Tareas"
      assert_select ".faq-anatomy-card .faq-anatomy-part", Block::TYPES.size
      assert_select ".faq-anatomy-part[data-part='number'] .faq-anatomy-tip", /Una cifra y de qué es/
    end
  end

  test "the assistant's, the search's, the undo's and the widget's answers each play an animation of the real pieces, with nothing to press" do
    sign_in_as users(:mariano)

    get faq_url

    assert_select ".faq-panel[data-id='assistant'] .faq-demo-assistant[aria-hidden='true']" do
      assert_select ".builder .card-name", "Mudanza de la oficina"
      assert_select ".ai-field .faq-demo-placeholder", "Decime qué agregar o cambiar"
      assert_select ".ai-field .faq-demo-ask", "Sumá las tareas que dice este PDF"
      assert_select ".faq-demo-file", "presupuesto-mudanza.pdf"
      assert_select ".ai-field .attach-drop b", "Soltá acá para el asistente"
      assert_select ".ai-field .faq-demo-attached .attach-name", "presupuesto-mudanza.pdf"
      assert_select ".faq-demo-veil"
      assert_select ".faq-demo-new .faq-demo-typed", 3
      assert_select ".faq-demo-new .faq-demo-ticked"
      assert_select ".faq-demo-new .faq-demo-by-hand", "Comprar cajas y cinta"
      assert_select ".faq-demo-who-ai", "Asistente"
      assert_select ".faq-demo-who-you", "Vos"
      assert_select ".faq-demo-saved", "Guardada 15:42"
      assert_select ".instruction-bar", "Armo una lista de tareas…"
      assert_select ".faq-demo-undo"
    end
    assert_select ".faq-panel[data-id='search'] .faq-demo-search[aria-hidden='true']" do
      assert_select ".ai-field .faq-demo-placeholder", "¿Qué tarjeta estás buscando?"
      assert_select ".ai-field .faq-demo-ask", "¿A quién llamo si se corta la luz?"
      assert_select ".faq-demo-all .entry", 4
      assert_select ".faq-demo-found .entry", 2
      assert_select ".faq-demo-found .entry-peek", "Juan Pérez arregla la instalación eléctrica del local"
    end
    assert_select ".faq-panel[data-id='recover'] .faq-demo-recover[aria-hidden='true']" do
      assert_select ".builder .card-name", "Contador"
      assert_select ".line-av", "MR"
      assert_select ".faq-demo-gone .part-remove"
      assert_select ".faq-demo-undo"
    end
    assert_select ".faq-panel[data-id='widget'] .faq-demo-widget[aria-hidden='true']" do
      assert_select ".ai-launcher .ai-chat"
      assert_select ".ai-head", "Asistente"
      assert_select ".ai-me", "¿Quién nos lleva los balances?"
      assert_select ".ai-it", /Está en la tarjeta Contador/
      assert_select ".ai-field .faq-demo-placeholder", "Preguntame sobre El Ombú"
      assert_select ".ai-field .faq-demo-ask", "¿Quién nos lleva los balances?"
    end
    assert_select ".faq-demo a, .faq-demo button, .faq-demo input, .faq-demo textarea", 0
  end

  test "the question about Claude wears Claude's mark, and shows how to install it and how to use it in two videos" do
    sign_in_as users(:mariano)

    get faq_url

    assert_select ".faq-side a.faq-link[href='#claude'] svg.claude-mark", 1, "after its name"
    assert_select ".faq-panel[data-id='claude'] h2 svg.claude-mark", 1, "before Claude"
    assert_select ".faq-panel[data-id='claude'] .faq-lead", /lo conectás con Affari Ferrari una sola vez/
    assert_select ".faq-panel[data-id='claude'] h3.faq-video-title", 2
    { install: "Cómo instalarlo", use: "Cómo usarlo" }.each do |part, title|
      video = IntroVideo.new("claude_#{part}")
      assert_select ".faq-panel[data-id='claude'] h3.faq-video-title + figure.intro-video[aria-label='#{title}']" do
        assert_select "[data-intro-video-audio-value=?]", @controller.helpers.audio_path("claude_#{part}_video.mp3")
        assert_select "[data-intro-video-length-value=?]", video.length.to_s
        assert_select ".intro-video-scene", video.scenes.size
        assert_select ".intro-video-stage .intro-video-cursor[data-intro-video-target=cursor]", 1
      end
    end
    assert_select ".faq-panel[data-id='claude'] figure.intro-video .intro-video-scene", /Affari Ferrari/
    assert_select ".faq-panel[data-id='claude'] figure.intro-video", text: %r{(^|\s)/affari-ferrari}, count: 0
  end

  test "the question about Claude says how Claude puts files on a card, and ends with the same question for the other assistants" do
    sign_in_as users(:mariano)

    get faq_url

    assert_select ".faq-panel[data-id='claude'] h2.faq-other", "¿Claude puede poner archivos en una tarjeta?"
    assert_select ".faq-panel[data-id='claude'] h2.faq-other + p.faq-lead", /Sitios web permitidos \(Allowed websites\), agregá affariferrari\.family, y pedíselo en un chat nuevo/
    assert_select ".faq-panel[data-id='claude'] h2.faq-other + p.faq-lead code", Rails.configuration.x.host
    assert_select ".faq-panel[data-id='claude'] .faq-answer > *:last-child", "No, todavía no. Pero si querés, pedíselo a Mariano."
    assert_select ".faq-panel[data-id='claude'] h2.faq-other + p.faq-lead", "No, todavía no. Pero si querés, pedíselo a Mariano."
    assert_select ".faq-panel[data-id='claude'] h2.faq-other", "¿Puedo usar la app desde ChatGPT, Gemini u otras?"
  end

  test "between the question about Claude's videos, the marketplace's address copies with a press, saying when the video writes it" do
    sign_in_as users(:mariano)
    written = IntroVideo.new("claude_install").scenes.find { |scene| scene.key == "claude_marketplace" }.start.to_i

    get faq_url

    assert_select ".faq-panel[data-id='claude'] figure.intro-video[aria-label='Cómo instalarlo'] + .faq-copy + h3.faq-video-title", 1
    assert_select ".faq-copy small", "La dirección del marketplace, la que se escribe en el 0:#{format("%02d", written)} del video"
    assert_select ".faq-copy button.faq-copy-field[type=button][data-controller=copy][data-copy-text-value='marianoggf/affari-ferrari'][data-action='copy#copy']" do
      assert_select "code", "marianoggf/affari-ferrari"
      assert_select ".faq-copy-do", "Copiar"
      assert_select ".faq-copy-done", "Copiada"
    end
  end

  test "in the video of how to use it, the card in the chat names its company once, and adds its words after a space" do
    sign_in_as users(:mariano)

    get faq_url

    assert_select ".faq-panel[data-id='claude'] .claude-msg", text: /creada en #{Regexp.escape(organizations(:aldea).name.delete_suffix("."))}\. ¿Querés/
    assert_select ".faq-panel[data-id='claude'] .claude-msg", text: /\.\./, count: 0
    assert_select ".faq-panel[data-id='claude'] .notes", text: /Segunda\. Cubre/
  end

  test "in the video of how to use it, Claude asks with its own picker: the related cards, then a new one" do
    sign_in_as users(:mariano)

    get faq_url

    related = I18n.t("faqs.show.claude_video.chat.related")
    options = css_select(".faq-panel[data-id='claude'] .claude-pick-option:not(.claude-pick-other) .claude-pick-text > span:first-child").map(&:text)
    assert_equal related[:cards].pluck(:title) + [ "+ Crear tarjeta nueva" ], options
    assert_select ".faq-panel[data-id='claude'] .claude-pick-why", related[:cards].first[:reason]
    assert_select ".faq-panel[data-id='claude'] .claude-msg", related[:answer]
  end

  test "neither of the question about Claude's videos shows while its recording says something else" do
    sign_in_as users(:mariano)
    said = I18n.t("faqs.show.questions.claude.use.scenes.claude_ask.says")
    I18n.backend.store_translations(:es, faqs: { show: { questions: { claude: { use: { scenes: { claude_ask: { says: "#{said} Y algo más." } } } } } } })

    get faq_url

    assert_select ".faq-panel[data-id='claude'] figure.intro-video", 1
    assert_select ".faq-panel[data-id='claude'] h3.faq-video-title", "Cómo instalarlo"
  ensure
    I18n.reload!
  end

  test "the frequent questions ask you to sign in first" do
    get faq_url

    assert_redirected_to new_session_url
  end

  test "the assistant is on the page, about the app, and the welcome invites to ask it" do
    sign_in_as users(:mariano)

    get faq_url

    assert_select ".faq .ai textarea[placeholder='Preguntame cómo se usa']"
    assert_select ".ai input[name=faq]"
    assert_select ".ai input[name=organization_id]", 0
    assert_select ".faq > .ai .ai-intro" do
      assert_select "h3", "¿En qué te ayudo?"
      assert_select "p", "Conozco estas preguntas frecuentes y cómo se usa la app."
    end
    assert_select ".faq-welcome .faq-note", /Preguntale al asistente/
  end

  test "at Christmas the welcome's sky greets with the season, and the video's home page stays the day's" do
    travel_to Time.zone.parse("2026-12-19 11:00") do
      sign_in_as users(:mariano)
      get faq_url
    end

    assert_select ".faq-welcome .faq-sky[data-part=night] .greeting", "¡Felices fiestas!"
    assert_select ".faq-welcome .faq-sky .cordillera-snow", 3
    assert_select ".intro-video-landing .greeting", I18n.t("organizations.index.greeting.day")
    assert_select ".intro-video-landing .cordillera-snow", 1
  end

  test "the welcome plays the introductory video: a scene for each part of its script, its audio and its bar" do
    sign_in_as users(:mariano)
    video = IntroVideo.new

    get faq_url

    assert_select ".faq-welcome .faq-sky + figure.intro-video + .faq-answer .faq-note", 1, "the video under the greeting, where else to ask under it"
    assert_select ".faq-welcome figure.intro-video[data-controller='intro-video'][data-state='idle']" do
      assert_select "[data-intro-video-audio-value=?]", @controller.helpers.audio_path("intro_video.mp3")
      assert_select "[data-intro-video-length-value=?]", video.length.to_s
      assert_select ".intro-video-scene", video.scenes.size
      video.scenes.each do |scene|
        assert_select ".intro-video-scene[data-start='#{scene.start}'][style='--length: #{scene.length}s'] .intro-video-title", scene.title
      end
      assert_select ".intro-video-bar button.intro-video-play[aria-label='Reproducir']"
      assert_select ".intro-video-bar .intro-video-track[role=slider][aria-label='Avance del video']"
      assert_select "audio[data-intro-video-target=audio]"
      assert_select ".intro-video-says, .intro-video-cc", false, "no subtitles"
    end
  end

  test "the video's home page lists the family's four companies, never one made after them" do
    [ "Delta SA", "Cuarzo SRL" ].each_with_index { |name, index| Organization.create!(name: name, created_at: (2 - index).days.ago) }
    Organization.create!(name: "Alfa de Prueba", created_at: 1.day.from_now)
    sign_in_as users(:mariano)

    get faq_url

    assert_select ".faq-welcome .intro-video-scene" do |scenes|
      assert_equal [ "Aldea S.A.", "Bosque SAS", "Cuarzo SRL", "Delta SA" ], css_select(scenes[1], ".intro-video-home .row-name").map(&:text)
      assert_select scenes[6], ".faq-demo-widget .faq-demo-placeholder", "Preguntame sobre Bosque SAS"
    end
  end

  test "the video's scenes are the app's own demos, after its own first scene and around the list of questions" do
    sign_in_as users(:mariano)

    get faq_url

    words = I18n.t("faqs.show.video.intro")
    companies = Organization.alphabetically
    intro = IntroVideo.new.scenes.first
    assert_select ".faq-welcome .intro-video-scene" do |scenes|
      assert_select scenes[0], ".intro-video-opening > .intro-video-welcome", "¡Bienvenido!", "the welcome the video stands on, and nothing else in it"
      assert_equal words[:things].values, css_select(scenes[0], ".intro-video-thing small").map(&:text), "where things were kept, each under its picture"
      assert_select scenes[0], ".intro-video-thing[style*='--x: '][style*='--gathers: '] svg", words[:things].size
      %w[ papel word pdf whatsapp mail cabeza ].each do |named|
        assert_select scenes[0], ".intro-video-thing[style*='--named: #{intro.at(named)}s']", 1, "one grows as the voice says #{named}"
      end
      assert_select scenes[0], ".intro-video-app[style*='--here: #{intro.at("acá")}s'] svg", 1, "the app's icon, where they all go"
      assert_select scenes[0], ".intro-video-app small", "Affari Ferrari", "with the app's name under it"
      assert_select scenes[0], ".intro-video-app[style*='--rises: #{intro.at("acá$+0.3")}s']", 1, "it goes up once the voice says acá"
      asks, answers = intro.at("preguntás"), intro.at("contesta")
      assert_select scenes[0], ".intro-video-chat" do
        assert_select ".intro-video-asker[style='--at: #{(asks - 0.3).round(3)}s'] svg.intro-video-woman", 1, "one of the family shows just before the voice says preguntás"
        assert_select ".intro-video-woman .intro-video-chatter[style='--at: #{asks}s; --for: 1.6s']", 1, "and her mouth moves while her question shows"
        assert_select ".intro-video-question[style='--at: #{asks}s']", words[:chat][:question], "her question, at preguntás"
        assert_select ".intro-video-thinking[style='--at: #{(asks + 0.8).round(3)}s; --for: #{(answers - asks - 0.8).round(3)}s'] i", 3, "the dots, until the answer"
        assert_select ".intro-video-answer[style='--at: #{answers}s']", words[:chat][:answer], "the answer, as the voice says it answers"
      end
      assert_operator intro.length - answers, :>, 4, "which stays to be read before the next scene"
      assert_equal companies.map(&:name), css_select(scenes[1], ".intro-video-home .row-name").map(&:text), "the home page's companies, as it lists them"
      assert_select scenes[1], ".intro-video-home .row .pill", companies.first.industry
      assert_select scenes[1], "li.intro-video-move[style^='--at: ']", companies.size
      assert_select scenes[1], ".intro-video-landing" do
        assert_select ".list-head .scene svg.cordillera .cordillera-sun", 1, "the home page's mountains, with the sun"
        assert_select ".list-head .greeting", I18n.t("organizations.index.greeting.day"), "by day, whatever the hour"
        assert_select ".list-head .app-title", I18n.t("app.name")
        assert_select ".list-head h1[data-controller=pick]", I18n.t("organizations.index.questions").first, "one of its questions, picked as the page picks it"
      end
      %w[ far near ].each do |range|
        assert_equal css_select(".landscape .landscape-#{range}").first["d"], css_select(scenes[1], ".intro-video-hills .landscape-#{range}").first["d"],
          "the mountains at the foot of every page"
      end
      assert_select scenes[2], ".faq-demo-add"
      assert_select scenes[2], ".faq-demo-steps", false, "the numbers belong to the answer's steps, which the video doesn't show"
      assert_select scenes[3], ".faq-demo-assistant"
      assert_select scenes[3], ".faq-demo-undo[data-cursor]", false, "the pointer stays on the ticked task until the next scene, never off to the corner first"
      assert_select scenes[4], ".intro-video-edit"
      assert_select scenes[5], ".faq-demo-search"
      assert_select scenes[6], ".faq-demo-widget"
      assert_select scenes[7], ".intro-video-pile"
      assert_equal [ "Bienvenida", *I18n.t("faqs.show.questions").values.pluck(:label) ], css_select(scenes[8], ".intro-video-questions .faq-link").map { |link| link.text.strip },
        "the questions as the sidebar lists them"
      assert_equal css_select(".faq-side .faq-link").map(&:inner_html), css_select(scenes[8], ".intro-video-questions .faq-link").map(&:inner_html),
        "with the same marks, Claude's included"
      outro = IntroVideo.new.scenes.index_by(&:key)["outro"]
      assert_select scenes[8], ".intro-video-help > .intro-video-faq-ai .ai-launcher.intro-video-press[style='--at: #{outro.at("tocás")}s'][data-cursor$=' #{outro.at("tocás")}']", 1,
        "the assistant's round button, there all along, is pressed when the voice says to"
      assert_select scenes[8], ".intro-video-faq-ai .ai-panel .ai-intro h3", I18n.t("assistant.intro.faq.title"), "and opens empty, as the page's"
      assert_select scenes[8], ".intro-video-faq-ai .ai-panel .faq-demo-placeholder", I18n.t("assistant.faq_placeholder")
      assert_select scenes[9], ".faq-demo-contanos .site-foot-link", "Contanos"
      closing = IntroVideo.new.scenes.last
      assert_select scenes[10], ".intro-video-ending svg > .intro-video-zoom[style*='--for: #{closing.at("$")}s'] > .intro-video-room", 1, "it ends on the owner, in his living room"
      assert_select scenes[10], ".intro-video-zoom text", "Mariano", "his name on his chest"
      assert_select scenes[10], ".intro-video-zoom .intro-video-mouth[style^='--at: ']", closing.phrases.size, "his mouth moves while the voice speaks"
      assert_select scenes[10], ".intro-video-home, .intro-video-sheet, .intro-video-bubble", false
      thanks = I18n.t("faqs.show.video.closing.thanks")
      assert_select scenes[10], ".intro-video-opening > .intro-video-ending[style*='--leaves: '] + .intro-video-welcome.intro-video-thanks b", thanks[:title], "and then on his thanks"
      assert_select scenes[10], ".intro-video-thanks span", thanks[:text]
      assert_select scenes[10], ".intro-video-thanks > b:first-child + svg + span", thanks[:text], "the title, a heart under it, and Los quiero"
      assert_select scenes[10], ".intro-video-thanks span + p", thanks[:note], "a word on how new the app is under it"
      assert_select scenes[10], ".intro-video-thanks span + p + p", thanks[:ask], "and the ask for feedback last"
      shows = scenes[10].at_css(".intro-video-thanks")["style"][/[\d.]+/].to_f
      assert_operator shows, :>, closing.at("$"), "once the voice is done"
      assert_in_delta 6.5, closing.length - shows, 0.15, "for six and a half seconds, and there the video ends"
    end
    assert_select ".faq-panel[data-id=cards] .faq-demo-add", 1, "the question about cards still shows its demo"
    assert_select ".faq-panel[data-id=feedback] .faq-demo-contanos", 1, "and the one about writing to Mariano, sending an idea"
  end

  test "adding a card ends on Publicar: the draft says so over the form, which stays and says it is published" do
    sign_in_as users(:mariano)

    get faq_url

    assert_select ".faq-panel[data-id=cards]" do
      assert_select ".faq-steps li", 4, "the answer has a step for each the demo lights"
      assert_select ".faq-steps li:last-child .faq-btn", "Publicar"
      assert_select ".faq-demo-steps li", 4
      assert_select ".faq-demo-form .faq-demo-top .saved-at", "Guardada 16:24 · Borrador"
      assert_select ".faq-demo-form .publish-split .add-card.publish[data-cursor='87%~ 89%']", "Publicar"
      assert_select ".faq-demo-form .publish-help", 0
      assert_select ".faq-demo-page .page-top .add-card", 0, "a card is added from the three dots"
      assert_select ".faq-demo-page .page-top .card-menu .me-item", "Agregar tarjeta"
      assert_select ".faq-demo-form .saved-at .faq-demo-drafted .unpublished", "Borrador", "what goes once it is published"
      assert_select ".faq-demo-form .builder + .toast", "Publicada. Ahora la ven todos."
      assert_select ".faq-demo-shown, .show", 0, "a card has no page but its form"
    end
  end

  test "the video's scene about editing edits the card the second scene added, and opens its history on how it was" do
    sign_in_as users(:mariano)

    get faq_url

    card, words = I18n.t("faqs.show.questions.cards.demo"), I18n.t("faqs.show.video.edit")
    assert_select ".faq-welcome .intro-video-scene" do |scenes|
      assert_select scenes[4], ".intro-video-edit-card, .show-edit", 0, "the card opens on its form: no page, no Editar"
      assert_select scenes[4], ".intro-video-edit-form .faq-demo-top .undo-redo + .show-clock[data-cursor='54%']", 1, "the history's clock, in the form's top row"
      assert_equal [ card[:text], words[:text] ], css_select(scenes[4], ".intro-video-edit-form .intro-video-edit-text[data-cursor] .intro-video-swap > span").map(&:text)
      assert_select scenes[4], ".intro-video-edit-form .saved-at", "Guardada 16:31"
      assert_select scenes[4], ".intro-video-history .modal-title", "Historial"
      assert_equal words[:versions], css_select(scenes[4], ".intro-video-history .version-when").map(&:text)
      assert_select scenes[4], ".intro-video-history .version-row[aria-pressed=true][data-cursor] .version-when", words[:versions].second, "the version before the card's own"
      assert_select scenes[4], ".intro-video-history .version-row .version-now", "Actual"
      assert_select scenes[4], ".intro-video-history .version-pane mark", card[:text]
    end
  end

  test "the video's scene about security piles up the measures of the question about who sees all this, and names it" do
    sign_in_as users(:mariano)

    get faq_url

    privacy = I18n.t("faqs.show.questions.privacy")
    assert_select ".faq-welcome .intro-video-scene" do |scenes|
      assert_select scenes[7], ".intro-video-pile > .intro-video-lock[style*='--shuts: '] svg", 1, "a padlock before the pile"
      assert_equal privacy[:measures].pluck(:title), css_select(scenes[7], ".intro-video-pile li b").map(&:text)
      assert_select scenes[7], ".intro-video-pile li.intro-video-move[style*='--x: '][style*='--y: '][style*='--tilt: ']", privacy[:measures].size
      assert_equal [ "Bienvenida", *I18n.t("faqs.show.questions").values.pluck(:label) ], css_select(scenes[7], ".intro-video-side .faq-link").map(&:text),
        "over the pile, the questions as the sidebar lists them"
      assert_select scenes[7], ".intro-video-side > .intro-video-press:nth-last-child(2) .faq-link.intro-video-hover[data-cursor]", privacy[:label], "the one before last is pressed"
    end
  end

  test "nothing in the video shows its markup as text" do
    sign_in_as users(:mariano)

    get faq_url

    assert_select ".intro-video-stage" do |stages|
      assert_no_match(/&lt;|&amp;lt;/, stages.first.to_html, "a tag was escaped: markup went through a translation or a string that isn't HTML-safe")
    end
  end

  test "in the video the company's page has more cards than in its answer, and in the search's scene they pile up" do
    sign_in_as users(:mariano)

    get faq_url

    cards = I18n.t("faqs.show.video.cards.existing")
    search = IntroVideo.new.scenes.index_by(&:key)["search"]
    assert_operator cards.size, :>=, 7
    assert_select ".faq-welcome .intro-video-scene" do |scenes|
      assert_equal cards.first(5).pluck(:title), css_select(scenes[2], ".faq-demo-page .entry-name").map(&:text)
      assert_select scenes[5], ".intro-video-scroll[style*='--at: #{search.at("tiempo")}s'][style*='--back: #{search.at("suerte-0.3")}s'] > div > .faq-demo-search", 1
      assert_select scenes[5], ".faq-demo-all .entry.intro-video-move.intro-video-grow[style^='--at: ']", 70
      times = css_select(scenes[5], ".faq-demo-all .intro-video-grow").map { |entry| entry["style"][/[\d.]+/].to_f }
      assert_operator times.last - times[-2], :<, (times[1] - times[0]) / 5, "faster and faster"
      assert_select scenes[5], ".faq-demo-all .entry[data-cursor]", false, "the pointer doesn't wander over a list that scrolls away"
    end
    assert_select ".faq-panel[data-id=cards] .faq-demo-page .entry-name", I18n.t("faqs.show.questions.cards.demo.existing").size
    assert_select ".faq-panel[data-id=search] .intro-video-grow, .faq-panel[data-id=search] .intro-video-scroll", false
  end

  test "in the video the search is asked aloud after it is typed, and in its answer it is only typed" do
    sign_in_as users(:mariano)

    get faq_url

    search = IntroVideo.new.scenes.index_by(&:key)["search"]
    heard = I18n.t("faqs.show.video.search.heard")
    assert_select ".faq-welcome .intro-video-scene" do |scenes|
      assert_select scenes[5], ".faq-demo-search.intro-video-aloud[style*='--press: #{search.at("ejemplo")}s'][style*='--found: #{search.at("encontrar#3")}s']", 1
      glow = scenes[5].at_css(".faq-demo-search")["style"]
      assert_equal search.at("además"), glow[/--glow: ([\d.]+)s/, 1].to_f, "the microphone glows as the voice says it can be used"
      assert_operator glow[/--glow: ([\d.]+)s/, 1].to_f + glow[/--glows: ([\d.]+)s/, 1].to_f, :<, search.at("ahorrás"), "and is done before ahorrás"
      assert_select scenes[5], ".ai-field .ai-field-mic[data-cursor$=' #{search.at("ejemplo")} #{search.at("luis$+0.3")}']", 1, "the microphone is pressed at por ejemplo, and pressed again to stop"
      words = css_select(scenes[5], ".ai-field-live .ai-field-words i.intro-video-word")
      assert_equal "buscame información del gordo borracho medio ciruja que trabaja", words.first(9).map(&:text).join(" "), "what is said, as it is said"
      assert_equal "Luis", words.last.text, "without the quotes or the comma around it"
      assert_equal "--at: #{search.at("buscame#2")}s", words.first["style"]
      assert_equal "--at: #{search.at("luis")}s", words.last["style"]
      assert_equal heard.pluck(:title), css_select(scenes[5], ".intro-video-heard .entry-name").map(&:text)
      assert_select scenes[5], ".intro-video-heard .entry.intro-video-rise .entry-peek", heard.first[:peek]
    end
    assert_select ".faq-panel[data-id=search] .intro-video-aloud, .faq-panel[data-id=search] .ai-field-live, .faq-panel[data-id=search] .intro-video-heard", false
    assert_select ".faq-panel[data-id=search] .faq-demo-all .entry[data-cursor]", 3
  end

  test "in the video an idea is sent from the end of a company's page, and in its answer from an empty one" do
    sign_in_as users(:mariano)

    get faq_url

    words = I18n.t("faqs.show.video")
    assert_select ".faq-welcome .intro-video-scene" do |scenes|
      assert_select scenes[9], ".faq-demo-screen > .faq-demo-over .intro-video-company b", Organization.alphabetically.first.name
      assert_select scenes[9], ".faq-demo-screen > .faq-demo-over .entry-name", words.dig(:search, :cards).size
      assert_select scenes[9], ".faq-demo-box .faq-demo-ask", words.dig(:feedback, :idea)
      assert_select scenes[9], ".intro-video-desk > .faq-demo-contanos + .intro-video-reader.intro-video-move[style*='--walks: '][style*='--throws: '] svg .intro-video-sheet", 1,
        "who gets the idea, with it in his hands"
      assert_select scenes[9], ".intro-video-reader svg > .intro-video-room", 1, "in his living room, which goes by as he walks"
      assert_select scenes[9], ".intro-video-reader text", "Mariano"
      assert_select scenes[9], ".intro-video-reader .intro-video-mouth", false, "he doesn't speak here"
      bubbles = css_select(scenes[9], ".intro-video-reader .intro-video-bubble")
      assert_equal words.dig(:feedback, :answers), bubbles.map(&:text), "what he says, one thing and then the other"
      feedback = IntroVideo.new.scenes[9]
      throws = scenes[9].at_css(".intro-video-reader")["style"][/--throws: ([\d.]+)s/, 1].to_f
      walks = scenes[9].at_css(".intro-video-reader")["style"][/--walks: ([\d.]+)s/, 1].to_f
      assert_operator walks, :>, feedback.at("interés$"), "he walks while the voice says how much he cares"
      assert_operator throws, :>, walks + 2.5
      assert_operator bubbles.first["style"][/[\d.]+/].to_f, :>, throws + 0.8, "once the sheet is in the bin"
      assert_operator bubbles.last["style"][/[\d.]+/].to_f, :>=, bubbles.first["style"][/[\d.]+/].to_f + 2.5, "the second when the first is gone"
      assert_equal "--at: #{feedback.at("porque#2")}s", bubbles.last["style"], "which is as the voice says porque esa es su prioridad"
      assert_operator bubbles.last["style"][/[\d.]+/].to_f + 2, :<, IntroVideo.new.scenes[9].length, "and it stays to be read before the scene ends"
    end
    assert_select ".faq-panel[data-id=feedback] .intro-video-reader", false
    assert_select ".faq-panel[data-id=feedback] .faq-demo-over", false
    assert_select ".faq-panel[data-id=feedback] .faq-demo-box .faq-demo-ask", I18n.t("faqs.show.questions.feedback.demo.idea")
  end

  test "in the video the search and the widget ask what the voice asks, and in their answers what they asked" do
    sign_in_as users(:mariano)

    get faq_url

    words = I18n.t("faqs.show.video")
    assert_select ".faq-welcome .intro-video-scene" do |scenes|
      assert_select scenes[5], ".faq-demo-search .faq-demo-ask", words.dig(:search, :query)
      assert_select scenes[5], ".faq-demo-all .entry:not(.intro-video-grow) .entry-name", words.dig(:search, :cards).size
      assert_select scenes[5], ".faq-demo-found .entry-peek", words.dig(:search, :reasons).first
      assert_select scenes[6], ".intro-video-under > .entry-list .entry-name", words.dig(:search, :cards).size, "over the company's cards"
      assert_select scenes[6], ".intro-video-under > .faq-demo-widget .ai-me", words.dig(:widget, :question)
      assert_select scenes[6], ".faq-demo-widget .ai-it", words.dig(:widget, :answer)
      assert_select scenes[6], ".faq-demo-widget .faq-demo-placeholder", "Preguntame sobre #{Organization.alphabetically.second.name}"
      widget = IntroVideo.new.scenes.index_by(&:key)["widget"]
      asked = css_select(scenes[6], ".faq-demo-widget .intro-video-asked i.intro-video-word")
      assert_equal words.dig(:widget, :question), asked.map(&:text).join.strip, "the field writes the question whole"
      assert_equal widget.said("qué#2", "paso").map { |_, at| "--at: #{at}s" }, asked.map { |word| word["style"] }, "each word as the voice says it"
      assert_select scenes[6], ".faq-demo-widget .intro-video-asked[style='--sent: #{widget.at("paso$+0.4")}s']", 1
      assert_select scenes[6], ".faq-demo-widget .faq-demo-ask", false
    end
    assert_select ".faq-panel[data-id=widget] .faq-demo-ask", I18n.t("faqs.show.questions.widget.demo.question")
    assert_select ".faq-panel[data-id=widget] .intro-video-asked", false
    assert_select ".faq-panel[data-id=search] .faq-demo-ask", I18n.t("faqs.show.questions.search.demo.query")
    assert_select ".faq-panel[data-id=widget] .ai-me", I18n.t("faqs.show.questions.widget.demo.question")
    assert_select ".faq-panel[data-id=widget] .faq-demo-placeholder", "Preguntame sobre El Ombú"
  end

  test "the video's scenes slide as the app's pages do, follow the voice, and a pointer goes to what each of them presses" do
    sign_in_as users(:mariano)

    get faq_url

    video = IntroVideo.new
    assert_select ".faq-welcome .intro-video-stage .intro-video-cursor[data-intro-video-target=cursor]", 1
    assert_select ".faq-welcome .intro-video-scene" do |scenes|
      assert_equal video.scenes.map(&:enters), scenes.map { |scene| scene["data-enters"] }
      assert_equal video.scenes.map(&:leaves), scenes.map { |scene| scene["data-leaves"] }
      assert_equal video.scenes.map(&:cues), scenes.map { |scene| scene["data-cues"]&.then { |cues| JSON.parse(cues) } }
      assert_select scenes[0], "[data-cursor]", false, "nothing to press in the first scene"
      assert_select scenes[1], ".intro-video-home li:first-child .row.intro-video-hover[data-cursor]", 1, "the first company is pressed"
      assert_select scenes[1], "[data-cursor]", 1
      assert_select scenes[2], ".faq-demo-page .card-more[data-cursor='5.5%']"
      assert_select scenes[2], ".faq-demo-page .me-menu .me-item[data-cursor='9%']", "Agregar tarjeta"
      assert_select scenes[2], ".faq-demo-form .part-grip[data-cursor='65%~ 67% 80%~']"
      assert_select scenes[2], ".faq-demo-page .entry[data-cursor]", 3, "it wanders over the company's cards"
      assert_select scenes[8], ".faq-link[data-cursor$='~']", 1
      assert_select scenes[9], ".site-foot-link[data-cursor='6%']"
      scenes[1..-2].each { |scene| assert_select scene, "[data-cursor]", { minimum: 1 }, "every scene between the first and the last has the pointer on something" }
      assert_select scenes[9], ".intro-video-rest[data-cursor$='~']", 1, "it leaves when the owner shows"
      assert_select scenes[10], "[data-cursor]", false
      assert_equal [ "closing" ], IntroVideo::JOINS
      assert_equal [ scenes[10] ], scenes.select { |scene| scene["data-joins"] }, "only the last scene goes on from the one before, with no fade"
    end
  end

  test "the welcome has no video while its recording says something else" do
    sign_in_as users(:mariano)
    said = I18n.t("faqs.show.video.scenes.intro.says")
    I18n.backend.store_translations(:es, faqs: { show: { video: { scenes: { intro: { says: "#{said} Y algo más." } } } } })

    get faq_url

    assert_response :success
    assert_select ".faq-welcome h2", false, "the welcome has no title over the video"
    assert_select ".faq-welcome .intro-video", false
  ensure
    I18n.reload!
  end

  test "the frequent questions' own page has no ? beside the avatar" do
    sign_in_as users(:mariano)

    get faq_url

    assert_select ".me-faq", false
  end

  test "opening the frequent questions counts a visit in PostHog" do
    sign_in_as users(:mariano)

    freeze_time do
      assert_enqueued_with(job: PageViewJob, args: [ users(:mariano), "faq", { organization_id: nil, topic_id: nil, at: Time.current } ]) { get faq_url }
    end
  end
end
