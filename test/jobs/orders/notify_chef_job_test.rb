require "test_helper"
require_relative "../../support/telegram_message_recorder"

module Orders
  class NotifyChefJobTest < ActiveSupport::TestCase
    self.fixture_table_names = []

    setup do
      @family = Family.create!(name: "Семья", invite_code: "notify-chef-family")
      @customer = User.create!(telegram_id: 4_000_000_070, first_name: "Анна")
      @chef = User.create!(telegram_id: 4_000_000_071, first_name: "Иван")
      @membership = @family.family_members.create!(user: @chef, role: :chef)
      @order = @family.orders.create!(customer: @customer)
      @order.order_items.create!(dish_name_snapshot: "Каша", quantity: 2)
      @telegram = TelegramMessageRecorder.new
    end

    test "sends the order details to the chef's Telegram chat" do
      @telegram.job(NotifyChefJob).perform(@order.id, @chef.id)

      message = @telegram.messages.sole
      assert_equal @chef.telegram_id, message.fetch(:chat_id)
      assert_equal "Новый заказ №#{@order.id}\nСемья: Семья\nЗаказчик: Анна\n• Каша × 2", message.fetch(:text)
    end

    test "skips a recipient who is no longer a chef in the family" do
      @membership.update!(role: :member)

      @telegram.job(NotifyChefJob).perform(@order.id, @chef.id)

      assert_empty @telegram.messages
    end
  end
end
