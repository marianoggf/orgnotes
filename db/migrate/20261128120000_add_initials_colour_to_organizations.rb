# The initials get a colour of their own (none picks the one that goes with the circle's look), and blank initials
# now mean no letters, so the companies that had none get their name's, which is what their circle showed.
class AddInitialsColourToOrganizations < ActiveRecord::Migration[8.1]
  def up
    add_column :organizations, :initials_colour, :integer

    select_rows("SELECT id, name FROM organizations WHERE initials = ''").each do |id, name|
      initials = name.to_s.delete("&").split.first(2).map { |word| word[0] }.join.upcase
      execute "UPDATE organizations SET initials = #{quote(initials)} WHERE id = #{id.to_i}"
    end
  end

  def down
    remove_column :organizations, :initials_colour
  end
end
