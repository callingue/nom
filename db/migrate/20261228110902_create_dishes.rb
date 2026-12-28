class CreateDishes < ActiveRecord::Migration[8.1]
  def change
    create_table :dishes do |t|
      t.references :category, null: false, foreign_key: true
      t.string :name, null: false
      t.text :description
      t.text :ingredients_list, array: true, default: []
      t.string :photo_url
      t.boolean :is_available, null: false, default: true
      t.integer :weight_grams
      t.integer :kcal
      t.decimal :protein, precision: 5, scale: 1
      t.decimal :fat, precision: 5, scale: 1
      t.decimal :carbs, precision: 5, scale: 1
      t.timestamps
    end
  end
end
