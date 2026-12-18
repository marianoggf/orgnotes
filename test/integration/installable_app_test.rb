require "test_helper"

# What a phone's browser needs to install the app (decision 133).
class InstallableAppTest < ActionDispatch::IntegrationTest
  test "the manifest is there without a session, with the app's name, and opens it on its own" do
    get pwa_manifest_url(format: :json)

    assert_response :success
    manifest = response.parsed_body
    assert_equal I18n.t("app.name"), manifest["name"]
    assert_equal "standalone", manifest["display"]
    assert_equal "/", manifest["start_url"]
    assert_not_includes [ manifest["theme_color"], manifest["background_color"] ], "red"
  end

  test "the manifest has the icon in the two sizes Chrome asks for, at addresses that are there" do
    get pwa_manifest_url(format: :json)

    icons = response.parsed_body["icons"]
    assert_equal %w[ 192x192 512x512 512x512 ], icons.pluck("sizes")
    assert_equal [ nil, nil, "maskable" ], icons.pluck("purpose")
    icons.each do |icon|
      get icon["src"]
      assert_response :success, icon["src"]
      assert_equal "image/png", response.media_type
    end
  end

  test "every page points to the manifest, the sign-in page too" do
    get new_session_url
    assert_select "link[rel=manifest][href='#{pwa_manifest_path(format: :json)}']"

    sign_in_as users(:mariano)
    get faq_url
    assert_select "link[rel=manifest][href='#{pwa_manifest_path(format: :json)}']"
  end

  test "the page's root keeps the browser's offer to install, for the menu's item" do
    get new_session_url

    assert_select "html[data-controller~='install'][data-action~='beforeinstallprompt@window->install#keep'][data-action~='appinstalled@window->install#forget']"
  end
end
