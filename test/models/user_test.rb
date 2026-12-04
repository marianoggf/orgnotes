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

  test "their first name is the first word of Google's name" do
    assert_equal "Ana", users(:ana).first_name
  end

  test "leaving leaves their versions and what the others heard of them without an author" do
    topics(:papers).keep_version(user: users(:ana))
    version = topics(:papers).versions.last
    activity = topics(:papers).activities.last

    users(:ana).destroy

    assert_nil version.reload.user
    assert_nil activity.reload.user
  end

  test "the PIN is four numbers, typed twice the same, and only its hash is kept" do
    user = users(:ana)

    assert user.update(pin: "4821", pin_confirmation: "4821")
    assert user.authenticate_pin("4821")
    assert_not user.authenticate_pin("1234")
    assert_not_includes user.reload.attributes.values.compact.map(&:to_s), "4821"

    assert_not user.update(pin: "4821", pin_confirmation: "4822")
    assert user.errors.include?(:pin_confirmation)
    [ "123", "12345", "12a4", "" ].each do |pin|
      assert_not user.update(pin: pin, pin_confirmation: pin), "#{pin.inspect} isn't a PIN"
    end
  end

  test "a PIN guessed in the first tries is refused: the same number four times, or four in a row up or down" do
    %w[ 0000 7777 1234 0123 6789 9876 3210 ].each do |pin|
      assert_not users(:ana).update(pin: pin, pin_confirmation: pin), "#{pin} is too easy"
      assert users(:ana).errors.of_kind?(:pin, :exclusion)
    end
    %w[ 1235 1357 2580 7391 ].each do |pin|
      assert users(:ana).update(pin: pin, pin_confirmation: pin), "#{pin} is fine"
    end
  end

  test "someone without a PIN is still a user, as on their first sign-in" do
    users(:ana).update_columns(pin_digest: nil)

    assert users(:ana).reload.valid?
  end

  test "forgetting the PIN ends their sessions, so the next one chooses another" do
    users(:mariano).sessions.create!

    users(:mariano).forget_pin

    assert_not users(:mariano).reload.pin_digest?
    assert_empty users(:mariano).sessions
  end
end
