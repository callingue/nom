class CreateFamilies < ActiveRecord::Migration[8.1]
  def change
    create_table :families do |t|
      t.string :name, null: false
      t.string :invite_code, null: false

      t.timestamps
    end

    add_index :families, :invite_code, unique: true
  end
end
