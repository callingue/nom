module Orders
  class NotifyChefJob < NotificationJob
    def perform(order_id, chef_id)
      order = Order.find_by(id: order_id)
      return unless order

      chef = order.family.family_members.chef.find_by(user_id: chef_id)&.user
      return unless chef

      positions = order.order_items.order(:id).map { |item| "• #{item.dish_name_snapshot} × #{item.quantity}" }
      text = [ "Новый заказ №#{order.id}", "Семья: #{order.family.name}", "Заказчик: #{order.customer.first_name}", *positions ]

      send_telegram_message(chef, text.join("\n"))
    end
  end
end
