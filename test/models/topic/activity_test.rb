require "test_helper"

class Topic::ActivityTest < ActiveSupport::TestCase
  def save(topic, title, user:)
    draft = topic.edit_draft
    Current.set(user: user) { draft.update!(title: title) && draft.save_card }
  end

  test "an edit to a published card is an activity of whoever saved it, and a run of saves is one, brought up to the last" do
    save topics(:papers), "Uno", user: users(:ana)
    travel 10.minutes
    save topics(:papers), "Dos", user: users(:ana)

    activity = topics(:papers).activities.sole
    assert_equal [ "edited", users(:ana) ], [ activity.action, activity.user ]
    assert_in_delta Time.current, activity.updated_at, 1.second

    save topics(:papers), "Tres", user: users(:mariano)
    assert_equal [ users(:ana), users(:mariano) ], topics(:papers).activities.order(:id).map(&:user), "someone else starts their own"
  end

  test "a save long after the last one starts a new activity" do
    save topics(:papers), "Uno", user: users(:ana)
    travel Topic::Activity::RUN + 1.minute
    save topics(:papers), "Dos", user: users(:ana)

    assert_equal 2, topics(:papers).activities.count
  end

  test "an unpublished card makes none until it's published, which is one" do
    save topics(:idea), "Una idea", user: users(:mariano)
    assert_empty topics(:idea).activities

    Current.set(user: users(:mariano)) { topics(:idea).make_public }
    assert_equal [ "published" ], topics(:idea).activities.map(&:action)
  end

  test "deleting a published card is one, deleting an unpublished one isn't" do
    Current.set(user: users(:mariano)) do
      topics(:papers).soft_delete
      topics(:idea).soft_delete
    end

    assert_equal [ "deleted" ], topics(:papers).activities.map(&:action)
    assert_empty topics(:idea).activities
  end

  test "the news are what the others did in the last 30 days, newest first, not your own" do
    old = topics(:about).activities.create!(user: users(:ana), action: "edited", updated_at: 31.days.ago)
    edited = topics(:people).activities.create!(user: users(:ana), action: "edited", updated_at: 2.hours.ago)
    published = topics(:shed).activities.create!(user: users(:ana), action: "published", updated_at: 1.hour.ago)
    topics(:papers).activities.create!(user: users(:mariano), action: "edited")

    assert_equal [ published, edited ], Topic::Activity.news_for(users(:mariano)).to_a
    assert_not_includes Topic::Activity.news_for(users(:mariano)), old
  end

  test "a deleted card is in the news only by its deletion" do
    topics(:papers).activities.create!(user: users(:ana), action: "edited", updated_at: 1.hour.ago)
    Current.set(user: users(:ana)) { topics(:papers).soft_delete }

    assert_equal [ "deleted" ], Topic::Activity.news_for(users(:mariano)).map(&:action)
  end

  test "what came after the bell was last opened is new" do
    activity = topics(:people).activities.create!(user: users(:ana), action: "edited", updated_at: 1.hour.ago)
    assert Topic::Activity.unread_for?(users(:mariano))
    assert activity.new_to?(users(:mariano)), "everything is new to whoever never opened it"

    users(:mariano).update!(news_read_at: Time.current)
    assert_not Topic::Activity.unread_for?(users(:mariano))
    assert_not activity.new_to?(users(:mariano))

    travel 1.minute
    save topics(:people), "Otra vez", user: users(:ana)
    assert Topic::Activity.unread_for?(users(:mariano)), "what is done after it was opened is new"
  end
end
