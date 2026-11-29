require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "only allowed emails get in, whatever their case" do
    assert User.allowed?(" MarianoGGF@gmail.com ")
    assert_not User.allowed?("someone@example.com")
  end

  test "a first Google sign-in makes the user" do
    users(:mariano).destroy

    user = User.from_omniauth(google_auth(email: "MARIANOGGF@gmail.com", name: "Mariano"))

    assert_equal [ "marianoggf@gmail.com", "Mariano" ], [ user.email, user.name ]
    assert user.persisted?
  end

  test "a later one finds them and takes Google's name" do
    assert_no_difference "User.count" do
      assert_equal users(:mariano), User.from_omniauth(google_auth(email: "marianoggf@gmail.com", name: "Mariano G."))
    end
    assert_equal "Mariano G.", users(:mariano).reload.name
  end

  test "an email that isn't allowed, or isn't verified, gets nothing" do
    assert_nil User.from_omniauth(google_auth(email: "someone@example.com"))
    assert_nil User.from_omniauth(google_auth(email: "marianoggf@gmail.com", verified: false))
  end

  test "the developer strategy needs an allowed email too" do
    auth = OmniAuth::AuthHash.new(provider: "developer", uid: "marianoggf@gmail.com", info: { email: "marianoggf@gmail.com", name: "Mariano" })

    assert_equal users(:mariano), User.from_omniauth(auth)
    assert_nil User.from_omniauth(auth.merge(info: { email: "someone@example.com" }))
  end

  test "leaving takes their unpublished cards along, and leaves the published ones without a creator" do
    topics(:shed).update!(creator: users(:ana))
    idea = topics(:others_idea)

    users(:ana).destroy

    assert_not Topic.exists?(idea.id)
    assert_nil topics(:shed).reload.creator
  end
end
