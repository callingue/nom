class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.bigint :telegram_id, null: false
      t.string :first_name, null: false
      t.string :username
      t.string :avatar_url
      t.timestamps
    end

    add_index :users, :telegram_id, unique: true
  end
end
