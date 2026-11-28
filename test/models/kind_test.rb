require "test_helper"

class KindTest < ActiveSupport::TestCase
  test "a name of up to 15 characters, a colour in hex and one of the app's icons" do
    assert Kind.new(name: "Organigramas ok", color: "#2c7a7b", icon: "stamp").valid?
    assert_not Kind.new(name: "Organigramas ya!", color: "#2c7a7b", icon: "stamp").valid?
    assert_not Kind.new(name: "", color: "#2c7a7b", icon: "stamp").valid?
    assert_not Kind.new(name: "Otros", color: "teal", icon: "stamp").valid?
    assert_not Kind.new(name: "Otros", color: "#2c7a7b", icon: "rocket").valid?
  end

  test "a new card is General, and a kind with cards can't go" do
    assert_equal kinds(:general), Topic.new.kind
    assert_equal kinds(:general), Kind.ordered.first

    assert_not kinds(:general).destroy
    assert kinds(:news).destroy
  end
end
