require "test_helper"
require_relative "../../support/telegram_request_helpers"

module Api
  class MenuManagementTest < ActionDispatch::IntegrationTest
    include TelegramRequestHelpers

    setup do
      @family = Family.create!(name: "Семья", invite_code: "manage-menu-family")
      @foreign = Family.create!(name: "Чужая семья", invite_code: "manage-menu-foreign")
      @chef = add_user(4_000_000_120, :chef)
      @admin = add_user(4_000_000_121, :admin)
      @member = add_user(4_000_000_122, :member)
      @outsider = User.create!(telegram_id: 4_000_000_123, first_name: "Гость")
      @foreign.family_members.create!(user: @outsider, role: :chef)
      @category = @family.categories.create!(name: "Завтрак")
      @dish = @category.dishes.create!(name: "Каша", kcal: 200)
    end

    test "only chefs and admins can read and write the management catalog" do
      [ @chef, @admin ].each do |staff|
        get management_path, headers: authorization_header(staff.telegram_id)
        assert_response :ok

        assert_difference -> { @family.categories.count }, 1 do
          post management_path("/categories"), params: { name: "Ужин #{staff.id}", sort_order: 2 },
            headers: authorization_header(staff.telegram_id), as: :json
        end
        assert_response :created
      end

      get management_path, headers: authorization_header(@member.telegram_id)
      assert_response :forbidden
      assert_no_difference "Category.count" do
        post management_path("/categories"), params: { name: "Чужая правка" },
          headers: authorization_header(@member.telegram_id), as: :json
      end
      assert_response :forbidden

      patch management_path("/dishes/#{@dish.id}"), params: { is_available: false },
        headers: authorization_header(@member.telegram_id), as: :json
      assert_response :forbidden
      assert @dish.reload.is_available?

      get management_path, headers: authorization_header(@outsider.telegram_id)
      assert_response :not_found
      post management_path("/categories"), params: { name: "Чужая правка" }, as: :json
      assert_response :unauthorized
    end

    test "manages categories and dish availability without exposing hidden dishes to customers" do
      patch management_path("/categories/#{@category.id}"), params: { name: "Утро", sort_order: 4 }, headers: chef_headers, as: :json
      assert_response :ok
      assert_equal [ "Утро", 4 ], @category.reload.attributes.values_at("name", "sort_order")

      post management_path("/dishes"), params: { category_id: @category.id, name: "Сырники", kcal: 220, protein: "12.5",
        weight_grams: 180, ingredients_list: [ "Творог" ], is_available: false }, headers: chef_headers, as: :json
      assert_response :created
      hidden_id = response.parsed_body.fetch("id")

      get management_path, headers: chef_headers
      assert_response :ok
      hidden = response.parsed_body.fetch("categories").sole.fetch("dishes").find { |dish| dish.fetch("id") == hidden_id }
      assert_equal [ false, "12.5", [ "Творог" ] ], hidden.values_at("is_available", "protein", "ingredients_list")

      get api_family_menu_path(@family), headers: authorization_header(@member.telegram_id)
      assert_response :ok
      assert_equal [ @dish.id ], response.parsed_body.fetch("categories").sole.fetch("dishes").pluck("id")

      patch management_path("/dishes/#{hidden_id}"), params: { name: "Сырники с ягодами", is_available: true },
        headers: chef_headers, as: :json
      assert_response :ok
      assert Dish.find(hidden_id).is_available?
    end

    test "creates and edits portions with one default per dish" do
      previous_default = @dish.portions.create!(name: "Обычная", is_default: true)
      post management_path("/dishes/#{@dish.id}/portions"), params: { name: "Большая", multiplier: "1.5", is_default: true },
        headers: chef_headers, as: :json
      assert_response :created
      new_portion = @dish.portions.find(response.parsed_body.fetch("id"))
      assert_equal BigDecimal("1.5"), new_portion.multiplier
      assert new_portion.is_default?
      assert_not previous_default.reload.is_default?

      patch management_path("/dishes/#{@dish.id}/portions/#{previous_default.id}"), params: { is_default: true, name: "Средняя" },
        headers: chef_headers, as: :json
      assert_response :ok
      assert_equal "Средняя", previous_default.reload.name
      assert_equal [ previous_default.id ], @dish.portions.where(is_default: true).pluck(:id)
    end

    test "creates and edits modifier options, and updates the dish's linked groups in order" do
      post management_path("/modifier_groups"), params: { name: "Топпинги", is_multiple: true }, headers: chef_headers, as: :json
      assert_response :created
      group = @family.modifier_groups.find(response.parsed_body.fetch("id"))
      patch management_path("/modifier_groups/#{group.id}"), params: { scales_with_portion: true }, headers: chef_headers, as: :json
      assert_response :ok
      assert group.reload.scales_with_portion?

      post management_path("/modifier_groups/#{group.id}/options"), params: { name: "Мёд", kcal_delta: 30, fat_delta: "-0.5" },
        headers: chef_headers, as: :json
      assert_response :created
      option = group.modifier_options.find(response.parsed_body.fetch("id"))
      patch management_path("/modifier_groups/#{group.id}/options/#{option.id}"), params: { kcal_delta: 25 }, headers: chef_headers, as: :json
      assert_response :ok
      assert_equal [ 25, BigDecimal("-0.5") ], option.reload.attributes.values_at("kcal_delta", "fat_delta")

      other = @family.modifier_groups.create!(name: "Основа")
      patch management_path("/dishes/#{@dish.id}"), params: { modifier_group_ids: [ other.id, group.id ] }, headers: chef_headers, as: :json
      assert_response :ok
      assert_equal [ other.id, group.id ], @dish.dish_modifier_groups.order(:sort_order).pluck(:modifier_group_id)

      patch management_path("/dishes/#{@dish.id}"), params: { modifier_group_ids: [] }, headers: chef_headers, as: :json
      assert_response :ok
      assert_empty @dish.dish_modifier_groups.reload
    end

    test "isolates nested records and rolls back a dish update containing a foreign group" do
      foreign_category = @foreign.categories.create!(name: "Чужая категория")
      foreign_dish = foreign_category.dishes.create!(name: "Чужое блюдо")
      foreign_portion = foreign_dish.portions.create!(name: "Чужая порция")
      foreign_group = @foreign.modifier_groups.create!(name: "Чужие добавки")
      foreign_option = foreign_group.modifier_options.create!(name: "Чужая опция")
      group = @family.modifier_groups.create!(name: "Добавки")
      @dish.modifier_groups << group

      patch management_path("/dishes/#{@dish.id}"), params: { name: "Подмена", modifier_group_ids: [ foreign_group.id ] },
        headers: chef_headers, as: :json
      assert_response :not_found
      assert_equal "Каша", @dish.reload.name
      assert_equal [ group.id ], @dish.modifier_groups.reload.ids

      post management_path("/dishes"), params: { name: "Подмена", category_id: foreign_category.id }, headers: chef_headers, as: :json
      assert_response :not_found
      patch management_path("/dishes/#{foreign_dish.id}"), params: { is_available: false }, headers: chef_headers, as: :json
      assert_response :not_found
      patch management_path("/dishes/#{@dish.id}/portions/#{foreign_portion.id}"), params: { name: "Подмена" }, headers: chef_headers, as: :json
      assert_response :not_found
      patch management_path("/modifier_groups/#{group.id}/options/#{foreign_option.id}"), params: { name: "Подмена" },
        headers: chef_headers, as: :json
      assert_response :not_found
    end

    test "rejects invalid numbers and booleans before persistence" do
      patch management_path("/dishes/#{@dish.id}"), params: { kcal: "много" }, headers: chef_headers, as: :json
      assert_response 422
      assert_equal "kcal", response.parsed_body.dig("error", "field")

      patch management_path("/dishes/#{@dish.id}"), params: { is_available: "false" }, headers: chef_headers, as: :json
      assert_response 422
      assert_equal [ 200, true ], @dish.reload.attributes.values_at("kcal", "is_available")
    end

    private

    def management_path(suffix = "")
      "/api/families/#{@family.id}/menu/manage#{suffix}"
    end

    def chef_headers
      authorization_header(@chef.telegram_id)
    end

    def add_user(telegram_id, role)
      user = User.create!(telegram_id: telegram_id, first_name: "Участник")
      @family.family_members.create!(user: user, role: role)
      user
    end
  end
end
