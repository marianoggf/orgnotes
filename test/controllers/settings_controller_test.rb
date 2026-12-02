require "test_helper"

class SettingsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano) }

  test "settings show who you are, your picture's editor and signing out" do
    get settings_url

    assert_select ".settings .me-name", "Mariano Gonzalez"
    assert_select ".settings .avatar[data-modal-id-param='avatar-modal'] .me-av", "MG"
    assert_select "#avatar-modal input[name=look][value=initials][checked]"
    assert_select "#avatar-modal input[type=file][name='user[avatar]'][disabled]"
    assert_select "#avatar-modal input[type=submit][value='Guardar']"
    assert_select ".settings form[action='#{session_path}'] button", /Cerrar sesión/
  end

  test "the menu goes to settings, with no separate account page, and then to the frequent questions" do
    get settings_url

    assert_select ".me-menu a.me-item", count: 2
    assert_select ".me-menu a.me-item:nth-of-type(1)[href='#{settings_path}']", /Configuración/
    assert_select ".me-menu a.me-item:nth-of-type(2)[href='#{faq_path}']", /Preguntas frecuentes/
  end

  test "leaving a page closes the menu, so the next page never shows it open behind it" do
    get settings_url

    assert_select ".me[data-action~='turbo:visit@document->menu#close']"
  end

  test "a picture is uploaded and shows instead of the initials, and the initials take its place again" do
    patch settings_url, params: { user: { avatar: fixture_file_upload("photo.jpg", "image/jpeg") } }

    assert_redirected_to settings_url
    assert users(:mariano).reload.avatar.attached?

    get settings_url
    assert_select ".me-btn .me-av.has-image[style*='--img']"
    assert_select "#avatar-modal input[name=look][value=image][checked]"

    patch settings_url, params: { user: { avatar: "" } }

    assert_not users(:mariano).reload.avatar.attached?
  end

  test "saving the picture you have keeps it" do
    users(:mariano).avatar.attach(io: file_fixture("photo.jpg").open, filename: "photo.jpg")

    patch settings_url, params: { look: "image" }

    assert_redirected_to settings_url
    assert users(:mariano).reload.avatar.attached?
  end

  test "beside the avatar, a ? opens the frequent question on who sees all this" do
    get settings_url

    assert_select ".page-top .me > a.me-faq[href='#{faq_path(anchor: "privacy")}']"
  end
end
