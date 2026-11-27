require "test_helper"

class OrganizationsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano) }

  test "the list has every organization, alphabetically" do
    get root_url

    assert_response :success
    assert_equal [ "Aldea S.A.", "Bosque SAS" ], css_select(".row-name").map(&:text)
    assert_select "li[data-filter-text='aldea s.a. agropecuaria mendoza']"
  end

  test "an organization's page has its profile and its saved topics in order" do
    get organization_url(organizations(:aldea))

    assert_response :success
    assert_select "h1", "Aldea S.A."
    assert_select ".site.badge", "CUIT 30-11111111-1"
    assert_equal [ "A qué se dedican", "Con quién hablar", "Papeles" ], css_select(".entry-link").map(&:text)
    assert_select ".entry-peek", "Engorde de ganado en un campo de Mendoza."
    assert_select ".entries-find .entries-find-badge + input[type=search][placeholder='¿Qué estás buscando?'][data-filter-target=input]"
    assert_select "#details-modal input[name='organization[name]'][value='Aldea S.A.']"
  end

  test "the details form changes what the profile shows" do
    patch organization_url(organizations(:aldea)), params: { organization: { name: "Aldea SA", tagline: "Otro", subtitle: "Nuevo", badge: "", initials: "AS" } }

    assert_redirected_to organization_url(organizations(:aldea))
    assert_equal [ "Aldea SA", "Otro", "Nuevo", "", "AS" ], organizations(:aldea).reload.values_at(:name, :tagline, :subtitle, :badge, :initials)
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
end
