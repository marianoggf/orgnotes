require "test_helper"

class OrganizationsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup { sign_in_as users(:mariano) }

  test "the list has every organization, alphabetically" do
    get root_url

    assert_response :success
    assert_equal [ "Aldea S.A.", "Bosque SAS" ], css_select(".row-name").map(&:text)
    assert_select "input[type=search]", false
  end

  test "the app's name is over the question on the list, and on no company's page" do
    get root_url
    assert_select "title", "Affari Ferrari"
    assert_select ".list-head .app-title + h1", count: 1
    assert_select ".app-title", "Affari Ferrari"

    get organization_url(organizations(:aldea))
    assert_select ".app-title", false
  end

  test "the question comes with every option, for the browser to pick one" do
    get root_url

    questions = I18n.t("organizations.index.questions")
    assert_select "h1[data-controller=pick]", questions.first do |h1|
      assert_equal questions, JSON.parse(h1.first["data-pick-options-value"])
    end
  end

  test "the greeting and the sky follow the time of day" do
    travel_to Time.zone.parse("2026-11-27 18:00") do
      sign_in_as users(:mariano)
      get root_url
    end

    assert_select ".list-head[data-part=evening] .greeting", "¡Buenas tardes!"
    assert_select ".cordillera-sun[cy='82']"
    assert_select ".cordillera-moon-cut", count: 0

    travel_to Time.zone.parse("2026-11-27 22:00") do
      sign_in_as users(:mariano)
      get root_url
    end

    assert_select ".list-head[data-part=night] .greeting", "¡Buenas noches!"
    assert_select ".cordillera-moon-cut"
  end

  test "at dusk the greeting is still the afternoon's, as the sky behind it" do
    travel_to Time.zone.parse("2026-11-30 20:01") do
      get root_url
    end

    assert_select ".landscape[data-sky=dusk][data-part=evening]"
    assert_select ".list-head[data-part=evening] .greeting", "¡Buenas tardes!"
  end

  test "every page has the Andes at its foot, in the hour's colours, with the condor" do
    travel_to Time.zone.parse("2026-11-27 22:00") do
      sign_in_as users(:mariano)
      get root_url
    end

    assert_select ".landscape#landscape[data-turbo-permanent][data-part=night][data-sky=night][aria-hidden=true]" \
      "[data-controller=landscape]" do
      assert_select ".landscape-sky[data-landscape-target=sky] + svg.landscape-hills"
      assert_select ".landscape-sky .landscape-stars i", 64
      assert_select ".landscape-far + .landscape-mist + .landscape-mist + .condor-dodge[data-landscape-target=dodge]"
      assert_select ".condor-dodge > .condor[data-landscape-target=bird] path", 11
      assert_select ".condor-dodge + .landscape-near"
    end

    sign_in_as users(:mariano)
    get organization_url(organizations(:aldea))

    assert_select ".landscape .condor"
  end

  test "only the hunter's pages say what the toast may say when the condor falls" do
    get root_url

    assert_select "body[data-condor-shots]", false

    sign_in_as User.create!(email: ApplicationHelper::CONDOR_HUNTER, name: "Mauricio", pin: "7391")
    get root_url

    shots = JSON.parse(css_select("body").first["data-condor-shots"])
    assert_equal [ "Te vas a ir al infierno, forro.", "Sos muy mala leche", "Alejate de mis hijos, enfermo" ], shots
  end

  test "on the hunter's home page the sun says it when the condor falls, once the welcome is over" do
    sign_in_as users(:ana)
    get root_url

    assert_select ".sun-curse", false
    assert_select ".cordillera-face", false

    hunter = User.create!(email: ApplicationHelper::CONDOR_HUNTER, name: "Mauricio", pin: "7391")
    sign_in_as hunter
    get root_url

    assert_select ".sun-curse", false

    hunter.update!(welcome_closed_at: Time.current)
    travel_to Time.zone.parse("2026-06-01 12:00") do
      get root_url
    end

    assert_select ".list-head p.sun-curse[data-controller=curse][data-action='landscape:downed@document->curse#say']",
      "¡Pero qué pedazo de hijo de puta!"
    assert_select ".cordillera-face"
  end

  test "only Mauricio gets the glider, only Natalia the road with the Jeep and the family in it, only Cristina the Strada" do
    sign_in_as users(:ana)
    get root_url

    assert_select "#glider, #jeep, #strada", false

    sign_in_as User.create!(email: "mauricio_201@gmail.com", name: "Mauricio", pin: "7391")
    get root_url

    assert_select "#glider[data-turbo-permanent][data-controller=glider]" do
      assert_select ".glider-sky[aria-hidden=true] svg.glider[data-glider-target=plane]"
    end
    assert_select "#glider[data-glider-on-its-own-value=true]"
    assert_select "#jeep", false

    sign_in_as User.create!(email: "nataliagonzalezferrari@gmail.com", name: "Natalia", pin: "7391")
    get root_url

    assert_select "#jeep[data-turbo-permanent][data-controller=ride]" do
      assert_select "svg.ride-layer[aria-hidden=true] .ride-road-trace[data-ride-target=trace]"
      assert_select ".ride-car[data-ride-target=car] .ride-wheel", 2
      assert_select ".ride-car [clip-path] .ride-rider", 5
      assert_select ".ride-car [clip-path] .ride-smile", 5
      assert_select ".ride-car [clip-path] circle.ride-glasses", 2
      assert_select ".ride-car [clip-path] .ride-arm", 4
      assert_select ".ride-car [clip-path] .ride-seat", 1
    end
    assert_select "#jeep[data-ride-draw-value='3']"
    assert_select "#glider", false
    assert_select "#strada", false

    sign_in_as User.create!(email: "crisnamama@gmail.com", name: "Cristina", pin: "7391")
    get root_url

    assert_select "#strada[data-turbo-permanent][data-controller=ride][data-ride-dust-value=true]" do
      assert_select "svg.ride-layer .ride-track[data-ride-target=road]"
      assert_select ".ride-road-trace", false
      assert_select ".ride-car [clip-path] .ride-rider", 1
      assert_select ".ride-car [clip-path] circle.ride-sunglasses", 2
    end
    assert_select "#glider, #jeep", false
  end

  test "the development panel's pages get the glider, the Jeep and the Strada, none of them coming on its own" do
    sign_in_as users(:mariano)
    get root_url

    assert_select "#glider[data-glider-on-its-own-value=false]"
    assert_select "#jeep[data-ride-on-its-own-value=false]"
    assert_select "#strada[data-ride-on-its-own-value=false]"
  end

  test "at Christmas every page has the night's sky at any hour, with lights, snow, Santa's sleigh, pines and a snowman" do
    travel_to Time.zone.parse("2026-12-19 11:00") do
      sign_in_as users(:ana)
      get root_url
    end

    assert_select ".landscape[data-season=christmas][data-sky=night][data-part=night]" do
      assert_select ".landscape-sky .landscape-stars i", 64
      assert_select "svg.landscape-lights .landscape-bulb", 60
      assert_select "svg.landscape-lights .landscape-bulb.is-red", 30
      assert_select "svg.landscape-lights .landscape-bulb.is-green", 30
      assert_select ".landscape-snow i", 56
      assert_select ".landscape-sleigh[data-landscape-target=sleigh] svg.sleigh" do
        assert_select ".sleigh-reindeer", 3
        assert_select ".sleigh-reindeer.is-rudolph", 1
      end
      assert_select ".landscape-hills .landscape-far + .landscape-snowcaps"
      assert_select ".landscape-hills .landscape-near + .landscape-snowline"
      assert_select ".landscape-hills .landscape-pine", 9
      assert_select ".landscape-hills .landscape-pine.is-decorated .landscape-pine-light", 7
      assert_select ".landscape-hills .landscape-pine.is-decorated .landscape-pine-star"
      assert_select ".landscape-hills .landscape-snowman"
      assert_select ".condor-dodge > .condor[data-landscape-target=bird]"
    end
    assert_select ".list-head[data-part=night] .greeting", "¡Felices fiestas!"
    assert_select ".list-head .cordillera-moon-cut"
    assert_select ".list-head .cordillera-snow", 3
  end

  test "out of season the landscape has nothing of Christmas" do
    { "2026-12-07 22:00" => "night", "2027-01-07 12:00" => "day" }.each do |time, sky|
      travel_to Time.zone.parse(time) do
        sign_in_as users(:ana)
        get root_url
      end

      assert_select ".landscape[data-sky=#{sky}]:not([data-season])"
      assert_select ".landscape-lights, .landscape-snow, .landscape-sleigh, .landscape-snowcaps, .landscape-pine, .landscape-snowman", false
      assert_select ".list-head .cordillera-snow", 1
      assert_select ".greeting", { "night" => "¡Buenas noches!", "day" => "¡Buen día!" }.fetch(sky)
    end
  end

  test "the sky follows the sun in Mendoza: dawn, day, dusk" do
    { "06:00" => "dawn", "12:00" => "day", "20:40" => "dusk" }.each do |hour, sky|
      travel_to Time.zone.parse("2026-11-27 #{hour}") do
        sign_in_as users(:mariano)
        get root_url
      end

      assert_select ".landscape[data-sky=#{sky}]"
    end
  end

  test "an organization's page has its profile and its saved topics in order" do
    get organization_url(organizations(:aldea))

    assert_response :success
    assert_select "h1", "Aldea S.A."
    assert_select ".site.badge", "CUIT 30-11111111-1"
    assert_equal [ "A qué se dedican", "Con quién hablar", "Papeles" ], css_select(".entry-name").map(&:text)
    assert_select ".entry-peek", "Engorde de ganado en un campo de Mendoza."
    assert_select ".entries form.search-form[action='#{organization_searches_path(organizations(:aldea))}'] .ai-field .ai-field-badge + textarea[rows='1'][name=query][placeholder='¿Qué tarjeta estás buscando?'][data-search-target=input]"
    assert_select ".entries .ai-field[data-controller=microphone] button.ai-field-mic[aria-pressed=false][aria-label=Hablar]"
    assert_select ".entries form.search-form .ai-field button.ai-field-mic + button.ai-field-send[type=submit][aria-label=Enviar]"
    assert_select ".entries .ai-field[data-microphone-no-microphone-value='No tengo permiso para usar el micrófono'] .ai-field-words[data-microphone-target=words]"
    assert_select "#details-modal input[name='organization[name]'][value='Aldea S.A.']"
  end

  test "a company with few cards isn't offered to tidy them up" do
    get organization_url(organizations(:aldea))

    assert_select ".reorganization-offer", 0
  end

  test "while the proposals are off, a company offers no tidying up, nor leads to one waiting" do
    3.times { |index| organizations(:aldea).topics.create!(draft: false, title: "Otra #{index}") }
    Organization::Reorganization.start(organizations(:aldea), users(:mariano))

    get organization_url(organizations(:aldea))

    assert_select ".reorganization-offer", 0
    assert_select ".page-top .card-menu [role=menu] > *", 1
    assert_select ".page-top .card-menu a[href='#{organization_reorganization_path(organizations(:aldea))}']", 0
  end

  test "a company with enough cards is offered to tidy them up, under its list" do
    Setting.current.update!(proposals: true)
    3.times { |index| organizations(:aldea).topics.create!(draft: false, title: "Otra #{index}") }

    get organization_url(organizations(:aldea))

    assert_select ".entries + .reorganization-offer" do
      assert_select "strong", "¿Querés que el asistente proponga cómo ordenar las tarjetas de Aldea S.A.?"
      assert_select "form[action='#{organization_reorganization_path(organizations(:aldea))}'] button", "Proponer"
      assert_select "form[data-confirm-title='Proponer cambios'][data-confirm-button='Proponer']"
      assert_select "form[data-turbo-confirm*='no es para pelotudear'][data-confirm-html*='confirm-cost']"
      assert_select "form[data-confirm-html*='¿Querés que el asistente proponga cómo ordenar las tarjetas de Aldea S.A.?']"
      assert_select ".offer-x[data-action='dismiss#remember']"
    end
    assert_select ".reorganization-offer[data-controller=dismiss][data-dismiss-cookie-value='reorganization_offer_closed_#{organizations(:aldea).id}'][data-dismiss-days-value='15']"
    assert_select "dialog#confirm-modal .confirm-yes", "Seguir"
  end

  test "once its × closed the offer to tidy up, the note stays away while the cookie lasts, and the three dots still offer it" do
    Setting.current.update!(proposals: true)
    3.times { |index| organizations(:aldea).topics.create!(draft: false, title: "Otra #{index}") }
    cookies["reorganization_offer_closed_#{organizations(:aldea).id}"] = "1"

    get organization_url(organizations(:aldea))

    assert_select ".reorganization-offer", 0
    assert_select ".page-top .card-menu form[action='#{organization_reorganization_path(organizations(:aldea))}'][data-confirm-title='Proponer cambios'] button.me-item", /Proponer cambios/
    assert_select ".page-top .card-menu .me-item .beta-badge", "Beta"
    assert_select ".page-top > form .add-card", 0
    assert_select ".page-top .card-menu form[action='#{organization_topics_path(organizations(:aldea))}'] button.me-item:first-child", "Agregar tarjeta"
  end

  test "a closed offer doesn't hide a proposal waiting: the note and the three dots lead back to it" do
    Setting.current.update!(proposals: true)
    Organization::Reorganization.start(organizations(:aldea), users(:mariano))
    cookies["reorganization_offer_closed_#{organizations(:aldea).id}"] = "1"

    get organization_url(organizations(:aldea))

    assert_select ".reorganization-offer a[href='#{organization_reorganization_path(organizations(:aldea))}']", "Ver propuesta"
    assert_select ".reorganization-offer[data-controller=dismiss]", 0
    assert_select ".page-top .card-menu a.me-item[href='#{organization_reorganization_path(organizations(:aldea))}']", /Ver la propuesta/
  end

  test "while a proposal to tidy up waits, the note leads back to it" do
    Setting.current.update!(proposals: true)
    Organization::Reorganization.start(organizations(:aldea), users(:mariano))

    get organization_url(organizations(:aldea))

    assert_select ".reorganization-offer a[href='#{organization_reorganization_path(organizations(:aldea))}']", "Ver propuesta"
  end

  test "after one is applied, and while it can be undone, the note offers to undo it" do
    Setting.current.update!(proposals: true)
    reorganization = Organization::Reorganization.create!(organization: organizations(:aldea), user: users(:mariano))
    reorganization.propose("x", [ { "verb" => "rename", "what" => "x", "why" => "y", "cards" => [ { "topic_id" => topics(:about).id.to_s, "title" => "Qué hacen" } ] } ])
    reorganization.apply([ 0 ])

    get organization_url(organizations(:aldea))
    assert_select ".reorganization-offer strong", "Reorganizaste las tarjetas hoy."
    assert_select ".reorganization-offer form[action='#{organization_reorganization_undo_path(organizations(:aldea))}'] button", "Deshacer"

    topics(:about).revise { topics(:about).update!(title: "Otra") }
    get organization_url(organizations(:aldea))
    assert_select ".reorganization-offer", 0
  end

  test "each row in the list shows its card's kind: its icon in the tile and its name beside the title" do
    topics(:papers).update!(kind: kinds(:decisions))

    get organization_url(organizations(:aldea))

    assert_select ".entry .entry-title .kind-pill", count: 3
    assert_select ".entry:nth-child(3) .entry-title .entry-link .kind-pill[style='--kind: #b83280']", /\ADecisiones/
    assert_select ".entry:nth-child(3) .kind-pill > .kind-tip[aria-hidden=true]", "Algo que hay que decidir o que ya se decidió."
    assert_select ".entry:nth-child(1) .kind-pill", /\AGeneral/
    assert_select ".entry:nth-child(3) .entry-tile[style='--kind: #b83280'] svg path[d^='M12 4v16']"
  end

  test "the details form changes what the profile shows" do
    patch organization_url(organizations(:aldea)), params: { organization: { name: "Aldea SA", tagline: "Otro", subtitle: "Nuevo", badge: "" } }

    assert_redirected_to organization_url(organizations(:aldea))
    assert_equal [ "Aldea SA", "Otro", "Nuevo", "" ], organizations(:aldea).reload.values_at(:name, :tagline, :subtitle, :badge)
  end

  test "a blank name keeps the one it had" do
    patch organization_url(organizations(:aldea)), params: { organization: { name: " ", tagline: "Otro" } }

    assert_equal [ "Aldea S.A.", "Otro" ], organizations(:aldea).reload.values_at(:name, :tagline)
  end

  test "a logo is uploaded, and removed" do
    patch organization_url(organizations(:aldea)), params: { organization: { logo: fixture_file_upload("photo.jpg", "image/jpeg") } }
    assert organizations(:aldea).reload.logo.attached?

    patch organization_url(organizations(:aldea)), params: { organization: { logo: "" } }
    assert_not organizations(:aldea).reload.logo.attached?
  end

  test "a colour picked for the logo lets go of its image, and the cover keeps its own" do
    organizations(:aldea).logo.attach(io: file_fixture("photo.jpg").open, filename: "photo.jpg")

    patch organization_url(organizations(:aldea)), params: { organization: { logo: "", logo_hue: 3, cover_hue: 2 } }

    assert_not organizations(:aldea).reload.logo.attached?
    assert_equal [ 3, 2 ], organizations(:aldea).values_at(:logo_hue, :cover_hue)
  end

  test "the logo and cover editors offer the colours and an image, with the saved one picked" do
    get organization_url(organizations(:bosque))

    assert_select "#logo-modal .looks-logo .look input[type=radio]", Organization::HUES + 1
    assert_select "#logo-modal input[name='organization[logo_hue]'][value='2'][checked]"
    assert_select "#cover-modal input[name='organization[cover_hue]'][value='1'][checked]"
    assert_select "#logo-modal input[type=submit][value='Guardar']"
    assert_select ".avatar[style*='--h-bg:#dcf1e6']"
  end

  test "the initials and their colour are changed in the logo editor, and nowhere else" do
    get organization_url(organizations(:aldea))

    assert_select "#logo-modal input[name='organization[initials]'][value='AL'][maxlength='3']:not([placeholder])"
    assert_select "#logo-modal .looks-letters input[name='organization[initials_colour]']", Organization::INITIALS_COLOURS + 1
    assert_select "#logo-modal .looks-letters input[value=''][aria-label='Automático'][checked]"
    assert_select "#logo-modal .looks-letters label[style*='--i-fg:#ffffff'] input[aria-label=Blanco]"
    assert_select "#logo-modal .looks-letters label[style*='--i-fg:#1f1f1f'] input[aria-label=Negro]"
    assert_select "#cover-modal input[name='organization[initials]']", count: 0
    assert_select "#details-modal input[name='organization[initials]']", count: 0
  end

  test "initials saved from the logo editor show in the circle, in the colour picked, and blank ones leave it without letters" do
    patch organization_url(organizations(:aldea)), params: { organization: { logo_hue: 1, logo: "", initials: "AG", initials_colour: 1 } }
    follow_redirect!
    assert_select ".avatar[style*='--i-fg:#1f1f1f']", "AG"
    assert_select "#logo-modal .looks-letters input[value='1'][checked]"

    patch organization_url(organizations(:aldea)), params: { organization: { initials: "", initials_colour: "" } }
    follow_redirect!
    assert_select ".avatar", ""
    assert_select ".avatar[style*='--i-fg']", count: 0
    assert_nil organizations(:aldea).reload.initials_colour
  end

  test "a logo shows the initials over it" do
    organizations(:aldea).logo.attach(io: file_fixture("photo.jpg").open, filename: "photo.jpg")
    get organization_url(organizations(:aldea))

    assert_select ".avatar.has-image", "AL"
    assert_select "#logo-modal .preview-logo.has-image", "AL"
  end

  test "a cover is served as a lighter copy that the browser keeps" do
    organizations(:aldea).cover.attach(io: file_fixture("photo.jpg").open, filename: "photo.jpg")
    get organization_url(organizations(:aldea))
    path = css_select(".cover").first["style"][%r{url\('([^']+)'\)}, 1]

    get path
    assert_response :success
    assert_equal "image/webp", response.media_type
    assert_equal "max-age=#{100.years.to_i}, private, immutable", response.headers["Cache-Control"]
  end

  test "the list and a company's page say how deep they are, for the slide between pages" do
    get root_url
    assert_select "meta[name=view-transition][content=same-origin]"
    assert_select "body[data-depth='0']"

    get organization_url(organizations(:aldea))
    assert_select "body[data-depth='1']"
  end

  test "an unpublished card shows in the list only to its creator, marked as such" do
    get organization_url(organizations(:bosque))

    assert_equal [ "El galpón", "Una idea suelta" ], css_select(".entry-name").map(&:text)
    assert_select ".entry:nth-child(1) .unpublished", 0
    assert_select ".entry:nth-child(2) .entry-title .entry-link + .unpublished", "Borrador"

    sign_in_as users(:ana)
    get organization_url(organizations(:bosque))

    assert_equal [ "El galpón", "La idea de Ana" ], css_select(".entry-name").map(&:text)
  end

  test "the widget's empty conversation says it's the organization's assistant and how many cards it reads, the ones you see" do
    get organization_url(organizations(:bosque))

    assert_select ".ai-thread .ai-intro + #assistant_thread"
    assert_select ".ai-intro" do
      assert_select ".ai-intro-av .t-ico"
      assert_select "h3", "¿Qué querés saber de Bosque SAS?"
      assert_select "p", "Leo sus 2 tarjetas y busco en internet lo que falte."
    end

    get organization_url(organizations(:aldea))

    assert_select ".ai-intro .ai-intro-av", "AL"
    assert_select ".ai-intro p", "Leo sus 3 tarjetas y busco en internet lo que falte."
  end

  test "beside the avatar, a ? opens the frequent questions on their welcome, only on the home page" do
    get root_url
    assert_select ".me > a.me-faq[href='#{faq_path(anchor: "bienvenida")}'][aria-label='Preguntas frecuentes'] + .me-news + .me-btn"
    assert_select ".me-faq .me-faq-tip", "Preguntas frecuentes"

    get organization_url(organizations(:aldea))
    assert_select ".me-faq", 0
  end

  test "opening a company counts a visit in PostHog, with only its number" do
    sign_in_as users(:mariano)
    organization = organizations(:aldea)

    freeze_time do
      assert_enqueued_with(job: PageViewJob, args: [ users(:mariano), "organization", { organization_id: organization.id, topic_id: nil, at: Time.current } ]) { get organization_url(organization) }
    end
  end
end
