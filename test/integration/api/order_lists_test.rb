require "test_helper"
require_relative "../../support/telegram_request_helpers"

module Api
  class OrderListsTest < ActionDispatch::IntegrationTest
    include TelegramRequestHelpers

    setup do
      @family = Family.create!(name: "Семья", invite_code: "order-lists-family")
      @other_family = Family.create!(name: "Другая семья", invite_code: "order-lists-other")
      @member = User.create!(telegram_id: 4_000_000_050, first_name: "Анна")
      @chef = User.create!(telegram_id: 4_000_000_051, first_name: "Иван")
      @admin = User.create!(telegram_id: 4_000_000_052, first_name: "Ольга")
      @family.family_members.create!(user: @member)
      @family.family_members.create!(user: @chef, role: :chef)
      @family.family_members.create!(user: @admin, role: :admin)
      @other_family.family_members.create!(user: @member)
      @other_family.family_members.create!(user: @chef)
      @own_order = @family.orders.create!(customer: @member)
      @staff_order = @family.orders.create!(customer: @admin, chef: @chef, status: :cooking)
      @foreign_order = @other_family.orders.create!(customer: @member)
      @own_order.order_items.create!(dish_name_snapshot: "Каша", nutrition_snapshot: { kcal: 200 })
    end

    test "a member sees only their own orders in the requested family, including saved snapshots" do
      get api_family_orders_path(@family), headers: authorization_header(@member.telegram_id)

      assert_response :ok
      order = response.parsed_body.fetch("orders").sole
      assert_equal @own_order.id, order.fetch("id")
      assert_equal [ "Каша", { "kcal" => 200 } ], order.fetch("items").sole.values_at(
        "dish_name_snapshot", "nutrition_snapshot"
      )
    end

    test "a chef and an admin see all orders in their family newest first" do
      [ @chef, @admin ].each do |staff|
        get api_family_orders_path(@family), headers: authorization_header(staff.telegram_id)

        assert_response :ok
        orders = response.parsed_body.fetch("orders")
        assert_equal [ @staff_order.id, @own_order.id ], orders.pluck("id")
        assert_equal [ "cooking", @chef.id ], orders.first.values_at("status", "chef_id")
      end
    end

    test "a chef in one family has only member access in another" do
      get api_family_orders_path(@other_family), headers: authorization_header(@chef.telegram_id)

      assert_response :ok
      assert_empty response.parsed_body.fetch("orders")
    end

    test "a user without a membership cannot list orders in that family" do
      get api_family_orders_path(@other_family), headers: authorization_header(@admin.telegram_id)

      assert_response :not_found
    end

    test "listing requires Telegram authentication" do
      get api_family_orders_path(@family)

      assert_response :unauthorized
    end
  end
end
