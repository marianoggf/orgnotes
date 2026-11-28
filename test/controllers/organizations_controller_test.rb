require "test_helper"

class OrganizationsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano) }

  test "the list has every organization, alphabetically" do
    get root_url

    assert_response :success
    assert_equal [ "Aldea S.A.", "Bosque SAS" ], css_select(".row-name").map(&:text)
    assert_select "li[data-filter-text='aldea s.a. agropecuaria mendoza']"
  end

  test "the greeting and the sky follow the time of day" do
    travel_to Time.zone.parse("2026-11-27 18:00") do
      get root_url
    end

    assert_select ".list-head[data-part=evening] .greeting", "¡Buenas tardes!"
    assert_select ".cordillera-sun[cy='82']"
    assert_select ".cordillera-moon-cut", count: 0

    travel_to Time.zone.parse("2026-11-27 22:00") do
      get root_url
    end

    assert_select ".list-head[data-part=night] .greeting", "¡Buenas noches!"
    assert_select ".cordillera-moon-cut"
  end

  test "an organization's page has its profile and its saved topics in order" do
    get organization_url(organizations(:aldea))

    assert_response :success
    assert_select "h1", "Aldea S.A."
    assert_select ".site.badge", "CUIT 30-11111111-1"
    assert_equal [ "A qué se dedican", "Con quién hablar", "Papeles" ], css_select(".entry-link").map(&:text)
    assert_select ".entry-peek", "Engorde de ganado en un campo de Mendoza."
    assert_select ".entries form.search-form[action='#{organization_searches_path(organizations(:aldea))}'] .ai-field .ai-field-badge + textarea[rows='1'][name=query][placeholder='¿Qué tarjeta estás buscando?'][data-search-target=input]"
    assert_select ".entries .ai-field[data-controller=microphone] button.ai-field-mic[aria-pressed=false][aria-label=Hablar]"
    assert_select ".entries .ai-field[data-microphone-no-microphone-value='No tengo permiso para usar el micrófono'] .ai-field-words[data-microphone-target=words]"
    assert_select "#details-modal input[name='organization[name]'][value='Aldea S.A.']"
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

    assert_select "#logo-modal .looks .look input[type=radio]", Organization::HUES + 1
    assert_select "#logo-modal input[name='organization[logo_hue]'][value='2'][checked]"
    assert_select "#cover-modal input[name='organization[cover_hue]'][value='1'][checked]"
    assert_select "#logo-modal input[type=submit][value='Guardar']"
    assert_select ".avatar[style*='--h-bg:#dcf1e6']"
  end

  test "the initials are changed in the logo editor, with the name's as a placeholder, and nowhere else" do
    get organization_url(organizations(:aldea))

    assert_select "#logo-modal input[name='organization[initials]'][value='AL'][maxlength='3'][placeholder='AS'][data-look-target=initials][data-action='input->look#letters']"
    assert_select "#cover-modal input[name='organization[initials]']", count: 0
    assert_select "#details-modal input[name='organization[initials]']", count: 0
  end

  test "initials saved from the logo editor show in the circle, and blank ones show the name's" do
    patch organization_url(organizations(:aldea)), params: { organization: { logo_hue: 1, logo: "", initials: "AG" } }
    follow_redirect!
    assert_select ".avatar", "AG"

    patch organization_url(organizations(:aldea)), params: { organization: { logo_hue: 1, logo: "", initials: "" } }
    follow_redirect!
    assert_select ".avatar", "AS"
  end

  test "a logo shows the initials written over it, and none of the name's" do
    organizations(:aldea).logo.attach(io: file_fixture("photo.jpg").open, filename: "photo.jpg")
    get organization_url(organizations(:aldea))
    assert_select ".avatar.has-image", "AL"

    organizations(:aldea).update!(initials: "")
    get organization_url(organizations(:aldea))
    assert_select ".avatar.has-image", ""
    assert_select "#logo-modal .preview-logo.has-image", ""
  end

  test "the list and a company's page say how deep they are, for the slide between pages" do
    get root_url
    assert_select "meta[name=view-transition][content=same-origin]"
    assert_select "body[data-depth='0']"

    get organization_url(organizations(:aldea))
    assert_select "body[data-depth='1']"
  end
end
