class CreateOrderItems < ActiveRecord::Migration[8.1]
  def change
    create_table :order_items do |t|
      t.references :order, null: false, foreign_key: true
      t.references :dish, foreign_key: { on_delete: :nullify }
      t.integer :quantity, null: false, default: 1
      t.string :dish_name_snapshot, null: false
      t.string :portion_name_snapshot
      t.jsonb :modifiers_snapshot, null: false, default: []
      t.jsonb :nutrition_snapshot, null: false, default: {}
      t.string :comment
      t.timestamps
    end
  end
end
