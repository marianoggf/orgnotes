require "test_helper"

class ThemesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano) }

  test "the avatar menu offers Nocturo, and the company page turns to it" do
    get organization_url(organizations(:aldea))
    assert_select "body.theme-nocturo", count: 0
    assert_select ".me-menu form[action='#{theme_path}'] input[name=theme][value=nocturo]"
    assert_select ".me-menu form[action='#{theme_path}'] button", "Tema Nocturo"

    patch theme_url, params: { theme: "nocturo" }, headers: { "HTTP_REFERER" => organization_url(organizations(:aldea)) }

    assert_redirected_to organization_url(organizations(:aldea))
    assert users(:mariano).reload.nocturo?
    get organization_url(organizations(:aldea))
    assert_select "body.theme-nocturo"
    assert_select ".me-menu form[action='#{theme_path}'] button", "Tema claro"
  end

  test "it is the company page's look: the other pages stay light" do
    users(:mariano).update!(theme: "nocturo")

    get root_url

    assert_select "body.theme-nocturo", count: 0
  end

  test "back to the light one" do
    users(:mariano).update!(theme: "nocturo")

    patch theme_url, params: { theme: "classic" }

    assert_redirected_to root_url
    assert users(:mariano).reload.classic?
  end

  test "a theme that doesn't exist changes nothing" do
    patch theme_url, params: { theme: "neon" }

    assert_response :unprocessable_entity
    assert users(:mariano).reload.classic?
  end
end
