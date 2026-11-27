# The company page takes one colour for everyone; only the logo and the cover keep a colour of their own, picked in
# their editor. Every organization starts again from the first one.
class ReplaceOrganizationHueWithLogoHueAndCoverHue < ActiveRecord::Migration[8.1]
  def change
    remove_column :organizations, :hue, :integer, default: 0, null: false
    add_column :organizations, :logo_hue, :integer, default: 0, null: false
    add_column :organizations, :cover_hue, :integer, default: 0, null: false
  end
end
