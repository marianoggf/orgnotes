require "test_helper"

class OrganizationTest < ActiveSupport::TestCase
  test "takes its slug from the name and uses it in urls" do
    organization = Organization.create!(name: "Crisnama SAS")

    assert_equal "crisnama-sas", organization.slug
    assert_equal "crisnama-sas", organization.to_param
  end

  test "starts with the first colour for its logo and its cover, and takes only the ones there are" do
    organization = Organization.create!(name: "Nueva")

    assert_equal [ 0, 0 ], [ organization.logo_hue, organization.cover_hue ]
    assert_not organization.update(logo_hue: Organization::HUES)
    assert_not organization.update(cover_hue: -1)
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
