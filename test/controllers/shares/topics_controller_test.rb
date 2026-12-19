require "test_helper"

class Shares::TopicsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @share = Share.create!(user: users(:mariano), text: "El techo del galpón")
    sign_in_as users(:mariano)
  end

  test "every card the user sees, company by company, each a button that takes the share to it" do
    get share_topics_url(@share)

    assert_response :success
    assert_equal [ "Aldea S.A.", "Bosque SAS" ], css_select(".share-group .share-heading").map(&:text)
    assert_equal [ "A qué se dedican", "Con quién hablar", "Papeles", "El galpón", "Una idea suelta" ], css_select(".share-hit b").map(&:text)
    assert_select "form[action='#{share_card_path(@share)}'][data-filter-target=item] input[name=topic_id][value='#{topics(:shed).id}']"
    assert_select "form[data-filter-text='El galpón #{topics(:shed).kind.name}']"
    assert_select "input[type=search][data-filter-target=input][data-action='input->filter#narrow']"
    assert_select "[data-filter-target=none][hidden]", "Ninguna tarjeta con ese nombre."
    assert_select ".share-always .share-new", "Crear una tarjeta nueva"
    assert_select "a.back[href='#{share_path(@share)}']"
  end

  test "someone else's share isn't there" do
    get share_topics_url(Share.create!(user: users(:ana), text: "De Ana"))

    assert_response :not_found
  end
end
