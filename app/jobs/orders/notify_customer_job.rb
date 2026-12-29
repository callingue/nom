require "bigdecimal/util"

module Orders
  class NotifyCustomerJob < NotificationJob
    def perform(order_id)
      order = Order.ready.find_by(id: order_id)
      return unless order

      items = order.order_items.order(:id).to_a
      positions = items.map do |item|
        [ "• #{item.dish_name_snapshot} × #{item.quantity}", item.portion_name_snapshot, *item.modifiers_snapshot ]
          .compact.join(" · ")
      end
      text = [ "Заказ №#{order.id} готов!", nutrition_summary(items), *positions ]

      send_telegram_message(order.customer, text.join("\n"))
    end

    private

    def nutrition_summary(items)
      snapshots = items.filter_map do |item|
        snapshot = item.nutrition_snapshot
        snapshot if snapshot.is_a?(Hash) && snapshot["kcal"].is_a?(Numeric)
      end
      return "КБЖУ не рассчитано." if snapshots.empty?

      totals = %w[ weight kcal protein fat carbs ].map do |metric|
        snapshots.sum { |snapshot| (snapshot[metric] || 0).to_d }
      end
      label = if snapshots.size == items.size
        "КБЖУ заказа"
      else
        "КБЖУ по позициям с данными (#{snapshots.size} из #{items.size})"
      end
      values = format("%d г, %d ккал, белки %.1f г, жиры %.1f г, углеводы %.1f г", *totals)

      "#{label}: #{values}"
    end
  end
end
