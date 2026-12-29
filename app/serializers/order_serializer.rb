class OrderSerializer
  def initialize(order)
    @order = order
  end

  def as_json(*)
    @order.as_json(only: %i[ id family_id customer_id chef_id status comment scheduled_for created_at ]).merge(
      items: @order.order_items.sort_by(&:id).map do |item|
        item.as_json(only: %i[
          id dish_id quantity comment dish_name_snapshot portion_name_snapshot modifiers_snapshot nutrition_snapshot
        ])
      end
    )
  end
end
