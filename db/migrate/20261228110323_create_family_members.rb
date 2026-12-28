class CreateFamilyMembers < ActiveRecord::Migration[8.1]
  def change
    create_table :family_members do |t|
      t.references :family, null: false, foreign_key: true, index: false
      t.references :user, null: false, foreign_key: true
      t.integer :role, null: false, default: 0
      t.timestamps

      t.index [:family_id, :user_id], unique: true
    end
  end
end
