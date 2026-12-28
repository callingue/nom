class CreateModifierGroups < ActiveRecord::Migration[8.1]
  def change
    create_table :modifier_groups do |t|
      t.references :family, null: false, foreign_key: true
      t.string :name, null: false
      t.boolean :is_required, null: false, default: false
      t.boolean :is_multiple, null: false, default: false
      t.boolean :scales_with_portion, null: false, default: false
      t.timestamps
    end
  end
end
