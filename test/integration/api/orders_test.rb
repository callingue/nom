require "test_helper"
require_relative "../../support/telegram_request_helpers"

module Api
  class OrdersTest < ActionDispatch::IntegrationTest
    include TelegramRequestHelpers

    setup do
      @user = User.create!(telegram_id: 4_000_000_040, first_name: "Анна")
      @family = Family.create!(name: "Семья", invite_code: "orders-api-family")
      @family.family_members.create!(user: @user)
      category = @family.categories.create!(name: "Завтрак")
      @dish = category.dishes.create!(name: "Каша", kcal: 200)
      @portion = @dish.portions.create!(name: "Большая", multiplier: 1.5)
      group = @family.modifier_groups.create!(name: "Добавки")
      @dish.modifier_groups << group
      @option = group.modifier_options.create!(name: "Мёд", kcal_delta: 20)
    end

    test "creates an order for the authenticated customer with server-calculated snapshots" do
      other_user = User.create!(telegram_id: 4_000_000_041, first_name: "Иван")
      other_family = Family.create!(name: "Другая семья", invite_code: "orders-api-other")
      attributes = {
        customer_id: other_user.id, family_id: other_family.id, chef_id: other_user.id, status: "ready",
        comment: "К завтраку",
        items: [
          item(quantity: 2, dish_name_snapshot: "Подмена", portion_name_snapshot: "Подмена",
            modifiers_snapshot: [ "Подмена" ], nutrition_snapshot: { kcal: 1 })
        ]
      }

      assert_difference [ "Order.count", "OrderItem.count" ], 1 do
        post api_family_orders_path(@family), params: attributes,
          headers: authorization_header(@user.telegram_id), as: :json
      end

      assert_response :created
      order = response.parsed_body.fetch("order")
      assert_equal [ @user.id, @family.id, "pending", "К завтраку" ], order.values_at(
        "customer_id", "family_id", "status", "comment"
      )
      assert_nil Order.find(order.fetch("id")).chef_id
      line = order.fetch("items").sole
      assert_equal [ @dish.id, 2, "Каша", "Большая", [ "Мёд" ] ], line.values_at(
        "dish_id", "quantity", "dish_name_snapshot", "portion_name_snapshot", "modifiers_snapshot"
      )
      assert_equal 640, line.fetch("nutrition_snapshot").fetch("kcal")
    end

    test "returns the failing item index and rolls back the entire request" do
      assert_no_difference [ "Order.count", "OrderItem.count" ] do
        post api_family_orders_path(@family), params: { items: [ item, item(quantity: 0) ] },
          headers: authorization_header(@user.telegram_id), as: :json
      end

      assert_response 422
      assert_equal({ "error" => { "code" => "invalid_quantity", "item_index" => 1 } }, response.parsed_body)
    end

    test "rejects an empty order" do
      post api_family_orders_path(@family), params: { items: [] },
        headers: authorization_header(@user.telegram_id), as: :json

      assert_response 422
      assert_equal({ "error" => { "code" => "invalid_items" } }, response.parsed_body)
    end

    test "returns not found for a family without membership" do
      other_family = Family.create!(name: "Другая семья", invite_code: "orders-api-no-membership")

      assert_no_difference "Order.count" do
        post api_family_orders_path(other_family), params: { items: [ item ] },
          headers: authorization_header(@user.telegram_id), as: :json
      end

      assert_response :not_found
    end

    test "requires Telegram authentication" do
      post api_family_orders_path(@family), params: { items: [ item ] }, as: :json

      assert_response :unauthorized
    end

    private

    def item(**overrides)
      { dish_id: @dish.id, portion_id: @portion.id, modifier_option_ids: [ @option.id ] }.merge(overrides)
    end
  end
end
