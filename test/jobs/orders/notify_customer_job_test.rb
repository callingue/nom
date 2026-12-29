require "test_helper"
require_relative "../../support/telegram_message_recorder"

module Orders
  class NotifyCustomerJobTest < ActiveSupport::TestCase
    self.fixture_table_names = []

    setup do
      family = Family.create!(name: "Семья", invite_code: "notify-customer-family")
      @customer = User.create!(telegram_id: 4_000_000_072, first_name: "Анна")
      @order = family.orders.create!(customer: @customer, status: :ready)
      @telegram = TelegramMessageRecorder.new
    end

    test "sends the customer snapshot names and nutrition totals without multiplying quantity again" do
      @order.order_items.create!(
        dish_name_snapshot: "Каша", quantity: 2, portion_name_snapshot: "Большая", modifiers_snapshot: [ "Мёд" ],
        nutrition_snapshot: { weight: 420, kcal: 560, protein: 12.1, fat: 4.2, carbs: 19.3 }
      )
      @order.order_items.create!(
        dish_name_snapshot: "Сырник",
        nutrition_snapshot: { weight: 100, kcal: 120, protein: 8.2, fat: 2.4, carbs: 7.7 }
      )

      @telegram.job(NotifyCustomerJob).perform(@order.id)

      message = @telegram.messages.sole
      assert_equal @customer.telegram_id, message.fetch(:chat_id)
      assert_equal <<~TEXT.chomp, message.fetch(:text)
        Заказ №#{@order.id} готов!
        КБЖУ заказа: 520 г, 680 ккал, белки 20.3 г, жиры 6.6 г, углеводы 27.0 г
        • Каша × 2 · Большая · Мёд
        • Сырник × 1
      TEXT
    end

    test "labels totals as partial when any position has no nutrition snapshot" do
      @order.order_items.create!(dish_name_snapshot: "Чай")
      @order.order_items.create!(dish_name_snapshot: "Каша", nutrition_snapshot: { kcal: 0 })

      @telegram.job(NotifyCustomerJob).perform(@order.id)

      text = @telegram.messages.sole.fetch(:text)
      assert_includes text, "КБЖУ по позициям с данными (1 из 2): 0 г, 0 ккал"
      assert_includes text, "• Чай × 1"
    end

    test "reports missing nutrition and keeps the message within Telegram's limit" do
      @order.order_items.create!(dish_name_snapshot: "Б" * 4_100)

      @telegram.job(NotifyCustomerJob).perform(@order.id)

      text = @telegram.messages.sole.fetch(:text)
      assert_includes text, "КБЖУ не рассчитано."
      assert_equal Telegram::BotClient::MAX_MESSAGE_LENGTH, text.length
      assert text.end_with?("...")
    end

    test "skips orders that are not ready" do
      @order.update!(status: :cooking)

      @telegram.job(NotifyCustomerJob).perform(@order.id)

      assert_empty @telegram.messages
    end
  end
end
