require "test_helper"

class OrganizationTest < ActiveSupport::TestCase
  test "takes its slug from the name and uses it in urls" do
    organization = Organization.create!(name: "Crisnama SAS")

    assert_equal "crisnama-sas", organization.slug
    assert_equal "crisnama-sas", organization.to_param
  end

  test "gets the next colour" do
    assert_equal Organization.count % Organization::HUES, Organization.create!(name: "Nueva").hue
  end

  test "needs a name and a unique slug" do
    assert_not Organization.new(name: "").valid?
    assert_not Organization.new(name: "Otra", slug: "aldea").valid?
  end

  test "lists alphabetically, ignoring case" do
    Organization.create!(name: "altair")

    assert_equal [ "Aldea S.A.", "altair", "Bosque SAS" ], Organization.alphabetically.pluck(:name)
  end
end
