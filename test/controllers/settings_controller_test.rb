require "test_helper"

class SettingsControllerTest < ActionDispatch::IntegrationTest
  test "settings show who you are and signing out" do
    sign_in_as users(:mariano)

    get settings_url

    assert_select ".settings .me-name", "Mariano Gonzalez"
    assert_select ".settings form[action='#{session_path}'] button", /Cerrar sesión/
  end
end
