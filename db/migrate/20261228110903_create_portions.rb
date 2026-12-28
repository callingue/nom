class CreatePortions < ActiveRecord::Migration[8.1]
  def change
    create_table :portions do |t|
      t.references :dish, null: false, foreign_key: true
      t.string :name, null: false
      t.decimal :multiplier, precision: 4, scale: 2, null: false, default: 1.0
      t.boolean :is_default, null: false, default: false
      t.timestamps

      t.index :dish_id, unique: true, where: "is_default", name: "index_portions_on_default_dish"
    end
  end
end
