require "test_helper"

class SkiesControllerTest < ActionDispatch::IntegrationTest
  test "Mariano's pages have the development panel, with the landscape's buttons, the sky's and the welcome's" do
    sign_in_as users(:mariano)
    get root_url

    assert_select "details.dev-panel[data-controller=dev-panel][data-dev-panel-landscape-outlet='#landscape']" do
      assert_select "button[data-action='dev-panel#condor']", "Mandar el cóndor"
      assert_select "button[data-action='dev-panel#hunt']", "Cazar el cóndor"
      assert_select "button[data-action='dev-panel#star']", "Estrella fugaz"
      assert_select "button[data-action='dev-panel#glider']", "Mandar el planeador"
      assert_select "button[data-dev-panel-car-param=jeep]", "Mandar la Jeep"
      assert_select "button[data-dev-panel-car-param=strada]", "Mandar la Strada"
      assert_select "form[action='#{sky_path}'][data-turbo=false] button", 6
      assert_select "form[action='#{welcome_path}'] button", 2
      assert_select "form[action='#{welcome_path}']:not(:has(input[name=as])) button", "Ver la intro del sol"
      assert_select "form[action='#{welcome_path}'] input[name=as][value=hunter]"
    end
    shots = JSON.parse(css_select(".dev-panel").first["data-dev-panel-shots-value"])
    assert_equal 3, shots.size
  end

  test "anyone else's pages have no panel, and the sky can't be picked" do
    sign_in_as users(:ana)
    get root_url
    assert_select ".dev-panel", false

    patch sky_url, params: { part: "night" }
    assert_response :not_found
  end

  test "the developer strategy's session has the panel, whoever signed in" do
    email = users(:ana).email
    auth = OmniAuth::AuthHash.new(provider: "developer", uid: email, info: { email: email, name: "Ana" })
    allowed = Rails.configuration.x.allowed_emails
    Rails.configuration.x.allowed_emails = allowed | [ email ]
    get omniauth_callback_path(:developer), env: { "omniauth.auth" => auth }
    Rails.configuration.x.allowed_emails = allowed

    get root_url
    assert_select ".dev-panel"
  end

  test "a picked part of the day turns the sky and the greeting, and Ahora brings back the clock" do
    travel_to Time.zone.parse("2026-11-27 12:00") do
      sign_in_as users(:mariano)

      patch sky_url, params: { part: "night" }, headers: { "HTTP_REFERER" => faq_url }
      assert_redirected_to faq_url
      get root_url
      assert_select ".landscape[data-sky=night][data-part=night]"
      assert_select ".greeting", "¡Buenas noches!"
      assert_select ".dev-panel form:has(button.is-on) input[name=part][value=night]"

      patch sky_url, params: { part: "dusk" }
      get root_url
      assert_select ".landscape[data-sky=dusk][data-part=evening]"
      assert_select ".greeting", "¡Buenas tardes!"

      patch sky_url
      assert_redirected_to root_url
      get root_url
      assert_select ".landscape[data-sky=day][data-part=day]"
      assert_select ".greeting", "¡Buen día!"
    end
  end

  test "Christmas can be picked out of season, and then the panel sends Santa's sleigh too" do
    travel_to Time.zone.parse("2026-06-21 12:00") do
      sign_in_as users(:mariano)
      get root_url
      assert_select ".landscape[data-season]", false
      assert_select "button[data-action='dev-panel#sleigh']", false

      patch sky_url, params: { part: "christmas" }
      get root_url
      assert_select ".landscape[data-season=christmas][data-sky=night][data-part=night]"
      assert_select ".greeting", "¡Felices fiestas!"
      assert_select ".dev-panel form:has(button.is-on) input[name=part][value=christmas]"
      assert_select ".dev-panel button[data-action='dev-panel#sleigh']", "Mandar a Papá Noel"

      patch sky_url, params: { part: "easter" }
      get root_url
      assert_select ".landscape[data-season]", false
    end
  end
end
