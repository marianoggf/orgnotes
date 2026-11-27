require "test_helper"

class SettingsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano) }

  test "settings show who you are, changing your picture and signing out" do
    get settings_url

    assert_select ".settings .me-name", "Mariano Gonzalez"
    assert_select ".settings .me-av", "MG"
    assert_select ".settings input[type=file][name='user[avatar]']"
    assert_select ".avatar-actions button", text: "Quitar foto", count: 0
    assert_select ".settings form[action='#{session_path}'] button", /Cerrar sesión/
  end

  test "the menu goes to settings, with no separate account page" do
    get settings_url

    assert_select ".me-menu a.me-item", count: 1
    assert_select ".me-menu a.me-item[href='#{settings_path}']", /Configuración/
  end

  test "a picture is uploaded and shows instead of the initials, and is removed" do
    patch settings_url, params: { user: { avatar: fixture_file_upload("photo.jpg", "image/jpeg") } }

    assert_redirected_to settings_url
    assert users(:mariano).reload.avatar.attached?

    get settings_url
    assert_select ".me-btn .me-av.has-image[style*='--img']"
    assert_select ".avatar-actions button[form=remove-avatar]", "Quitar foto"

    patch settings_url, params: { user: { avatar: "" } }

    assert_not users(:mariano).reload.avatar.attached?
  end
end
