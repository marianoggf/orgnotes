class CreateDriveBackups < ActiveRecord::Migration[8.1]
  def change
    create_table :drive_backups do |t|
      t.references :user, index: { unique: true }, null: false, foreign_key: true
      t.text :refresh_token, null: false
      t.string :file_id
      t.datetime :uploaded_at
      t.datetime :failed_at

      t.timestamps
    end
  end
end
