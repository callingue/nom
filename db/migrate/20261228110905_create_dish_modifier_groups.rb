class CreateDishModifierGroups < ActiveRecord::Migration[8.1]
  def change
    create_table :dish_modifier_groups do |t|
      t.references :dish, null: false, foreign_key: true, index: false
      t.references :modifier_group, null: false, foreign_key: true
      t.integer :sort_order, null: false, default: 0

      t.index [ :dish_id, :modifier_group_id ], unique: true, name: "idx_dish_mod_groups_unique"
    end
  end
end
