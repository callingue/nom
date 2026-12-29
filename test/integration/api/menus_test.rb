require "test_helper"
require_relative "../../support/telegram_request_helpers"

module Api
  class MenusTest < ActionDispatch::IntegrationTest
    include TelegramRequestHelpers

    setup do
      @user = User.create!(telegram_id: 4_000_000_020, first_name: "Анна")
      @family = Family.create!(name: "Семья", invite_code: "menu-test-family")
      @other_family = Family.create!(name: "Другая семья", invite_code: "menu-test-other")
      @user.family_members.create!(family: @family)
    end

    test "returns ordered categories with available dishes and their portions and modifier options" do
      dinner = @family.categories.create!(name: "Ужин", sort_order: 2)
      breakfast = @family.categories.create!(name: "Завтрак", sort_order: 1)
      @other_family.categories.create!(name: "Категория другой семьи")
      breakfast.dishes.create!(name: "Недоступное блюдо", is_available: false)
      dish = breakfast.dishes.create!(name: "Каша", ingredients_list: [ "Овсянка" ], kcal: 200, protein: 5.2)
      portion = dish.portions.create!(name: "Большая", multiplier: 1.5, is_default: true)
      toppings = @family.modifier_groups.create!(name: "Добавки", is_multiple: true)
      bases = @family.modifier_groups.create!(name: "Основа", is_required: true, scales_with_portion: true)
      dish.dish_modifier_groups.create!(modifier_group: toppings, sort_order: 2)
      dish.dish_modifier_groups.create!(modifier_group: bases, sort_order: 1)
      option = bases.modifier_options.create!(name: "Молоко", kcal_delta: 25, protein_delta: 1.2)

      get api_family_menu_path(@family), headers: authorization_header(@user.telegram_id)

      assert_response :ok
      assert_equal "no-store", response.headers["Cache-Control"]
      menu = response.parsed_body
      assert_equal({ "id" => @family.id, "name" => @family.name }, menu.fetch("family"))

      categories = menu.fetch("categories")
      assert_equal [ breakfast.id, dinner.id ], categories.pluck("id")
      assert_empty categories.last.fetch("dishes")
      dishes = categories.first.fetch("dishes")
      assert_equal [ dish.id ], dishes.pluck("id")
      dish_data = dishes.first
      assert_equal [ [ "Овсянка" ], 200, "5.2" ], dish_data.values_at("ingredients_list", "kcal", "protein")
      assert_equal(
        { "id" => portion.id, "name" => "Большая", "multiplier" => "1.5", "is_default" => true },
        dish_data.fetch("portions").sole
      )

      groups = dish_data.fetch("modifier_groups")
      assert_equal [ bases.id, toppings.id ], groups.pluck("id")
      assert_equal [ true, false, true, 1 ], groups.first.values_at(
        "is_required", "is_multiple", "scales_with_portion", "sort_order"
      )
      assert_equal [ option.id, "Молоко", 25, "1.2" ], groups.first.fetch("options").sole.values_at(
        "id", "name", "kcal_delta", "protein_delta"
      )
    end

    test "omits a modifier group from another family even when it is linked to a dish" do
      category = @family.categories.create!(name: "Завтрак")
      dish = category.dishes.create!(name: "Каша")
      foreign_group = @other_family.modifier_groups.create!(name: "Чужая группа")
      DishModifierGroup.insert_all!([ { dish_id: dish.id, modifier_group_id: foreign_group.id } ])

      get api_family_menu_path(@family), headers: authorization_header(@user.telegram_id)

      assert_response :ok
      dish_data = response.parsed_body.fetch("categories").sole.fetch("dishes").sole
      assert_empty dish_data.fetch("modifier_groups")
    end

    test "returns not found for a family without membership" do
      get api_family_menu_path(@other_family), headers: authorization_header(@user.telegram_id)

      assert_response :not_found
    end

    test "returns not found for an unknown family" do
      get api_family_menu_path(0), headers: authorization_header(@user.telegram_id)

      assert_response :not_found
    end

    test "requires Telegram authentication" do
      get api_family_menu_path(@family)

      assert_response :unauthorized
    end
  end
end
