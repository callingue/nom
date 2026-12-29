require "test_helper"
require "securerandom"
require "timeout"
require_relative "../../support/telegram_request_helpers"

module Api
  class OrderClaimConcurrencyTest < ActionDispatch::IntegrationTest
    include TelegramRequestHelpers

    # Separate database connections need to see the same committed setup records.
    self.use_transactional_tests = false

    setup do
      @chefs = []
      @family = Family.create!(name: "Семья", invite_code: SecureRandom.hex(8))
      2.times do
        chef = User.create!(telegram_id: SecureRandom.random_number(1 << 50) + 1, first_name: "Повар")
        @chefs << chef
        @family.family_members.create!(user: chef, role: :chef)
      end
      @order = @family.orders.create!(customer: @chefs.first)
    end

    teardown do
      @order&.destroy!
      if @family
        FamilyMember.where(family_id: @family.id).delete_all
        @family.destroy!
      end
      @chefs&.each(&:destroy!)
    end

    test "two simultaneous requests assign the order to exactly one chef" do
      path = api_family_order_status_path(@family, @order)
      backend_pids = Queue.new
      requests = []

      Order.with_connection do |connection|
        Order.transaction do
          # Release the row only after both requests are waiting for it in PostgreSQL.
          Order.lock.find(@order.id)
          @chefs.each { |chef| requests << claim_in_thread(path, chef, backend_pids) }

          Order.uncached do
            Timeout.timeout(10) do
              pids = requests.map { Integer(backend_pids.pop) }
              until pids.all? { |pid| connection.select_value("SELECT cardinality(pg_blocking_pids(#{pid})) > 0") }
                sleep 0.01
              end
            end
          end
        end
      end

      results = Timeout.timeout(10) { requests.map(&:value) }
      assert_equal [ 200, 409 ], results.map { |result| result.fetch(:status) }.sort
      winner = results.find { |result| result.fetch(:status) == 200 }
      loser = results.find { |result| result.fetch(:status) == 409 }
      assert_equal "invalid_status_transition", loser.fetch(:body).dig("error", "code")
      assert_equal winner.fetch(:chef_id), winner.fetch(:body).dig("order", "chef_id")
      assert_equal [ "cooking", winner.fetch(:chef_id) ], @order.reload.attributes.values_at("status", "chef_id")
    ensure
      requests&.each { |request| request.join(10) }
    end

    private

    def claim_in_thread(path, chef, backend_pids)
      Thread.new do
        Order.with_connection do |connection|
          backend_pids << connection.select_value("SELECT pg_backend_pid()")
          session = ActionDispatch::Integration::Session.new(Rails.application)
          session.patch(path, params: { status: "cooking" }, headers: authorization_header(chef.telegram_id), as: :json)

          { chef_id: chef.id, status: session.response.status, body: session.response.parsed_body }
        end
      end
    end
  end
end
