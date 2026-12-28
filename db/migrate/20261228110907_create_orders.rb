class CreateOrders < ActiveRecord::Migration[8.1]
  def change
    create_table :orders do |t|
      t.references :family, null: false, foreign_key: true
      t.references :customer, null: false, foreign_key: { to_table: :users }
      t.references :chef, foreign_key: { to_table: :users }
      t.integer :status, null: false, default: 0
      t.text :comment
      t.datetime :scheduled_for
      t.timestamps
    end
  end
end
