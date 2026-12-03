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

  test "starts with its name's initials, which can be left blank later" do
    organization = Organization.create!(name: "Crisnama SAS")

    assert_equal "CS", organization.initials
    assert_equal "XY", Organization.create!(name: "Otra", initials: "XY").initials
    assert organization.update!(initials: "")
    assert_equal "", organization.reload.initials
  end

  test "the initials follow the look until a colour is picked for them, from the ones there are" do
    organization = Organization.create!(name: "Nueva")

    assert_nil organization.initials_colour
    assert organization.update(initials_colour: Organization::INITIALS_COLOURS - 1)
    assert_not organization.update(initials_colour: Organization::INITIALS_COLOURS)
  end

  test "needs a name and a unique slug" do
    assert_not Organization.new(name: "").valid?
    assert_not Organization.new(name: "Otra", slug: "aldea").valid?
  end

  test "it changed when its details or one of its published cards last did, not a draft" do
    organization = organizations(:aldea)
    organization.update_columns(updated_at: 2.months.ago)
    organization.topics.update_all(updated_at: 3.months.ago)
    assert_in_delta 2.months.ago, organization.changed_at, 1.minute

    topics(:about).update_columns(updated_at: 1.hour.ago)
    topics(:new_draft).update_columns(updated_at: 1.minute.ago)
    assert_in_delta 1.hour.ago, organization.changed_at, 1.minute
  end

  test "lists alphabetically, ignoring case" do
    Organization.create!(name: "altair")

    assert_equal [ "Aldea S.A.", "altair", "Bosque SAS" ], Organization.alphabetically.pluck(:name)
  end
end
