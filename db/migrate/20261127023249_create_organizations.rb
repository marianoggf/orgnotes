class CreateOrganizations < ActiveRecord::Migration[8.1]
  def change
    create_table :organizations do |t|
      t.string :slug, null: false, index: { unique: true }
      t.string :name, null: false
      t.string :initials, null: false, default: ""
      t.string :tagline, null: false, default: ""
      t.text :subtitle, null: false, default: ""
      t.string :badge, null: false, default: ""
      t.integer :hue, null: false, default: 0

      # Kept as data: the list page searches them, and the assistant reads them.
      t.string :industry, null: false, default: ""
      t.string :city, null: false, default: ""
      t.integer :founded
      t.integer :employees
      t.string :stage, null: false, default: ""
      t.string :website, null: false, default: ""
      t.string :tags, array: true, null: false, default: []
      t.string :cuit, null: false, default: ""
      t.string :legal_name, null: false, default: ""
      t.string :address, null: false, default: ""

      t.timestamps
    end
  end
end
