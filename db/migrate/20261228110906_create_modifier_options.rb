class CreateModifierOptions < ActiveRecord::Migration[8.1]
  def change
    create_table :modifier_options do |t|
      t.references :modifier_group, null: false, foreign_key: true
      t.string :name, null: false
      t.integer :weight_delta_grams, null: false, default: 0
      t.integer :kcal_delta, null: false, default: 0
      t.decimal :protein_delta, precision: 5, scale: 1, null: false, default: 0
      t.decimal :fat_delta, precision: 5, scale: 1, null: false, default: 0
      t.decimal :carbs_delta, precision: 5, scale: 1, null: false, default: 0
      t.timestamps
    end
  end
end
