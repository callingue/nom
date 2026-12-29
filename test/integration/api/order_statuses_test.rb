require "test_helper"
require_relative "../../support/telegram_request_helpers"

module Api
  class OrderStatusesTest < ActionDispatch::IntegrationTest
    include TelegramRequestHelpers
    include ActiveJob::TestHelper

    setup do
      @family = Family.create!(name: "Семья", invite_code: "order-status-family")
      @customer = User.create!(telegram_id: 4_000_000_060, first_name: "Анна")
      @chef = User.create!(telegram_id: 4_000_000_061, first_name: "Иван")
      @admin = User.create!(telegram_id: 4_000_000_062, first_name: "Ольга")
      @family.family_members.create!(user: @customer)
      @family.family_members.create!(user: @chef, role: :chef)
      @family.family_members.create!(user: @admin, role: :admin)
      @order = @family.orders.create!(customer: @customer)
    end

    test "a chef takes an order and marks it ready" do
      assert_no_enqueued_jobs only: Orders::NotifyCustomerJob do
        update_status_as(@chef, "cooking")
      end

      assert_response :ok
      assert_equal [ "cooking", @chef.id ], response.parsed_body.fetch("order").values_at("status", "chef_id")

      assert_enqueued_with(job: Orders::NotifyCustomerJob, args: [ @order.id ]) do
        update_status_as(@chef, "ready")
      end

      assert_response :ok
      assert_equal [ "ready", @chef.id ], @order.reload.attributes.values_at("status", "chef_id")
    end

    test "a conflicting repeat of the ready request queues no second notification" do
      @order.update!(status: :cooking, chef: @chef)

      assert_enqueued_jobs 1, only: Orders::NotifyCustomerJob do
        update_status_as(@chef, "ready")
        assert_response :ok

        assert_no_enqueued_jobs only: Orders::NotifyCustomerJob do
          update_status_as(@chef, "ready")
          assert_response :conflict
        end
      end
    end

    test "a rolled back ready transition queues no notification" do
      @order.update!(status: :cooking, chef: @chef)

      assert_no_enqueued_jobs only: Orders::NotifyCustomerJob do
        Order.transaction do
          update_status_as(@chef, "ready")
          assert_response :ok
          raise ActiveRecord::Rollback
        end
      end

      assert @order.reload.cooking?
    end

    test "an admin can take an order and becomes the assigned chef" do
      update_status_as(@admin, "cooking")

      assert_response :ok
      assert_equal [ "cooking", @admin.id ], @order.reload.attributes.values_at("status", "chef_id")
    end

    test "a member cannot take even their own order" do
      update_status_as(@customer, "cooking")

      assert_response :forbidden
      assert @order.reload.pending?
      assert_nil @order.chef_id
    end

    test "only the assigned chef can finish a cooking order" do
      @order.update!(status: :cooking, chef: @chef)

      update_status_as(@admin, "ready")

      assert_response :forbidden
      assert @order.reload.cooking?
    end

    test "an already assigned order cannot be taken by another cook" do
      @order.update!(status: :cooking, chef: @chef)

      update_status_as(@admin, "cooking")

      assert_response :conflict
      assert_equal "invalid_status_transition", response.parsed_body.dig("error", "code")
      assert_equal @chef.id, @order.reload.chef_id
    end

    test "a pending order cannot be marked ready directly" do
      update_status_as(@chef, "ready")

      assert_response :conflict
      assert @order.reload.pending?
    end

    test "accepts only the implemented status changes" do
      update_status_as(@chef, "cancelled")

      assert_response 422
      assert_equal "invalid_status", response.parsed_body.dig("error", "code")
      assert @order.reload.pending?
    end

    test "scopes both the actor's membership and the order to the requested family" do
      other_family = Family.create!(name: "Другая семья", invite_code: "order-status-other")
      foreign_order = other_family.orders.create!(customer: @customer)

      update_status_as(@chef, "cooking", family: other_family, order: foreign_order)
      assert_response :not_found

      update_status_as(@chef, "cooking", order: foreign_order)
      assert_response :not_found
      assert foreign_order.reload.pending?
    end

    test "requires Telegram authentication" do
      patch api_family_order_status_path(@family, @order), params: { status: "cooking" }, as: :json

      assert_response :unauthorized
    end

    private

    def update_status_as(user, status, family: @family, order: @order)
      patch api_family_order_status_path(family, order), params: { status: status },
        headers: authorization_header(user.telegram_id), as: :json
    end
  end
end
