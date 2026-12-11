require "test_helper"

class NewsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:mariano) }

  test "the bell sits between the ? and the avatar on every page, with a dot when someone else did something" do
    [ root_url, edit_topic_url(topics(:papers).edit_draft), settings_url, faq_url ].each do |page|
      get page
      assert_select ".me .me-news .me-bell[aria-label='Novedades']", 1, page
      assert_select ".me-news turbo-frame#news[src='#{news_path}'][loading=lazy][target=_top]"
      assert_select ".me-bell-dot", false
    end

    topics(:people).activities.create!(user: users(:ana), action: "edited")
    get root_url
    assert_select ".me > a.me-faq + .me-news + .me-btn"
    assert_select ".me-bell .me-bell-dot[data-news-target=dot]"
  end

  test "the list is each day of what the others did, the new ones marked, each opening the card's history" do
    travel_to Time.zone.local(2026, 12, 4, 17, 0)
    topics(:people).keep_version
    topics(:people).keep_version
    users(:mariano).update!(news_read_at: 1.day.ago)
    topics(:people).activities.create!(user: users(:ana), action: "edited", updated_at: 1.hour.ago)
    topics(:shed).activities.create!(user: users(:ana), action: "published", updated_at: 2.days.ago)
    topics(:papers).activities.create!(user: users(:ana), action: "deleted", updated_at: 2.days.ago)
    topics(:papers).update_columns(deleted_at: 2.days.ago)
    topics(:about).activities.create!(user: users(:mariano), action: "edited")

    get news_url

    assert_select "turbo-frame#news" do
      assert_equal [ "Hoy", "Miércoles 2" ], css_select(".news-day").map(&:text)
      assert_select ".news-line li", 3
      assert_select ".news-line li.is-new", 1
      assert_select ".news-new", 1
      assert_select "li.is-edited.is-new a.news-item[href='#{topic_path(topics(:people), anchor: "versions-modal")}']" do
        assert_select ".news-icon svg"
        assert_select "time", "16:00"
        assert_select ".news-new", "Nuevo"
        assert_select ".news-what", /Ana editó\s+Con quién hablar/
        assert_select "small", "Aldea S.A."
      end
      assert_select "li.is-published a.news-item[href='#{topic_path(topics(:shed))}']", /Ana publicó\s+El galpón/
      assert_select "li.is-deleted .news-icon svg"
      modal = "deleted-card-#{topics(:papers).activities.sole.id}"
      assert_select "button.news-item[data-action='modal#open'][data-modal-id-param='#{modal}']", /Ana eliminó\s+Papeles/
      assert_select "dialog##{modal}" do
        assert_select ".modal-title", "Tarjeta eliminada"
        assert_select ".modal-body", "“Papeles”, de Aldea S.A., ya no está en la app porque la eliminó Ana. Pero no se perdió: si la necesitás, pedile a Mariano que la recupere."
      end
      assert_select "a.news-item[href*='#{topic_path(topics(:papers))}']", false
    end
  end

  test "with nothing from the others, it says so" do
    get news_url

    assert_select ".news-empty", "Nadie cambió nada en los últimos 30 días."
  end

  test "opening it reads it" do
    freeze_time
    patch news_url

    assert_response :no_content
    assert_equal Time.current, users(:mariano).reload.news_read_at
  end
end
