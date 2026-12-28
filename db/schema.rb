# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_28_110908) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "categories", force: :cascade do |t|
    t.bigint "family_id", null: false
    t.string "name", null: false
    t.integer "sort_order", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["family_id"], name: "index_categories_on_family_id"
  end

  create_table "dish_modifier_groups", force: :cascade do |t|
    t.bigint "dish_id", null: false
    t.bigint "modifier_group_id", null: false
    t.integer "sort_order", default: 0, null: false
    t.index ["dish_id", "modifier_group_id"], name: "idx_dish_mod_groups_unique", unique: true
    t.index ["modifier_group_id"], name: "index_dish_modifier_groups_on_modifier_group_id"
  end

  create_table "dishes", force: :cascade do |t|
    t.bigint "category_id", null: false
    t.string "name", null: false
    t.text "description"
    t.text "ingredients_list", default: [], array: true
    t.string "photo_url"
    t.boolean "is_available", default: true, null: false
    t.integer "weight_grams"
    t.integer "kcal"
    t.decimal "protein", precision: 5, scale: 1
    t.decimal "fat", precision: 5, scale: 1
    t.decimal "carbs", precision: 5, scale: 1
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id"], name: "index_dishes_on_category_id"
  end

  create_table "families", force: :cascade do |t|
    t.string "name", null: false
    t.string "invite_code", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["invite_code"], name: "index_families_on_invite_code", unique: true
  end

  create_table "family_members", force: :cascade do |t|
    t.bigint "family_id", null: false
    t.bigint "user_id", null: false
    t.integer "role", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["family_id", "user_id"], name: "index_family_members_on_family_id_and_user_id", unique: true
    t.index ["user_id"], name: "index_family_members_on_user_id"
  end

  create_table "modifier_groups", force: :cascade do |t|
    t.bigint "family_id", null: false
    t.string "name", null: false
    t.boolean "is_required", default: false, null: false
    t.boolean "is_multiple", default: false, null: false
    t.boolean "scales_with_portion", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["family_id"], name: "index_modifier_groups_on_family_id"
  end

  create_table "modifier_options", force: :cascade do |t|
    t.bigint "modifier_group_id", null: false
    t.string "name", null: false
    t.integer "weight_delta_grams", default: 0, null: false
    t.integer "kcal_delta", default: 0, null: false
    t.decimal "protein_delta", precision: 5, scale: 1, default: "0.0", null: false
    t.decimal "fat_delta", precision: 5, scale: 1, default: "0.0", null: false
    t.decimal "carbs_delta", precision: 5, scale: 1, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["modifier_group_id"], name: "index_modifier_options_on_modifier_group_id"
  end

  create_table "order_items", force: :cascade do |t|
    t.bigint "order_id", null: false
    t.bigint "dish_id"
    t.integer "quantity", default: 1, null: false
    t.string "dish_name_snapshot", null: false
    t.string "portion_name_snapshot"
    t.jsonb "modifiers_snapshot", default: [], null: false
    t.jsonb "nutrition_snapshot", default: {}, null: false
    t.string "comment"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["dish_id"], name: "index_order_items_on_dish_id"
    t.index ["order_id"], name: "index_order_items_on_order_id"
  end

  create_table "orders", force: :cascade do |t|
    t.bigint "family_id", null: false
    t.bigint "customer_id", null: false
    t.bigint "chef_id"
    t.integer "status", default: 0, null: false
    t.text "comment"
    t.datetime "scheduled_for"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["chef_id"], name: "index_orders_on_chef_id"
    t.index ["customer_id"], name: "index_orders_on_customer_id"
    t.index ["family_id"], name: "index_orders_on_family_id"
  end

  create_table "portions", force: :cascade do |t|
    t.bigint "dish_id", null: false
    t.string "name", null: false
    t.decimal "multiplier", precision: 4, scale: 2, default: "1.0", null: false
    t.boolean "is_default", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["dish_id"], name: "index_portions_on_default_dish", unique: true, where: "is_default"
    t.index ["dish_id"], name: "index_portions_on_dish_id"
  end

  create_table "users", force: :cascade do |t|
    t.bigint "telegram_id", null: false
    t.string "first_name", null: false
    t.string "username"
    t.string "avatar_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["telegram_id"], name: "index_users_on_telegram_id", unique: true
  end

  add_foreign_key "categories", "families"
  add_foreign_key "dish_modifier_groups", "dishes"
  add_foreign_key "dish_modifier_groups", "modifier_groups"
  add_foreign_key "dishes", "categories"
  add_foreign_key "family_members", "families"
  add_foreign_key "family_members", "users"
  add_foreign_key "modifier_groups", "families"
  add_foreign_key "modifier_options", "modifier_groups"
  add_foreign_key "order_items", "dishes", on_delete: :nullify
  add_foreign_key "order_items", "orders"
  add_foreign_key "orders", "families"
  add_foreign_key "orders", "users", column: "chef_id"
  add_foreign_key "orders", "users", column: "customer_id"
  add_foreign_key "portions", "dishes"
end
