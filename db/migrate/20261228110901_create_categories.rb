class CreateCategories < ActiveRecord::Migration[8.1]
  def change
    create_table :categories do |t|
      t.references :family, null: false, foreign_key: true
      t.string :name, null: false
      t.integer :sort_order, null: false, default: 0
      t.timestamps
    end
  end
end
