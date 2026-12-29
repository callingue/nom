module Api
  class OrdersController < AuthenticatedController
    def create
      body = request.request_parameters
      order = Orders::Create.new(
        family_id: request.path_parameters.fetch(:family_id),
        customer: current_user,
        items: body["items"],
        comment: body["comment"],
        scheduled_for: body["scheduled_for"]
      ).call

      render json: { order: order_payload(order) }, status: :created
    rescue Orders::Create::FamilyUnavailable
      head :not_found
    rescue Orders::Create::InvalidOrder => error
      render json: { error: { code: error.code, item_index: error.item_index }.compact }, status: :unprocessable_content
    end

    private

    def order_payload(order)
      order.as_json(only: %i[ id family_id customer_id status comment scheduled_for created_at ]).merge(
        items: order.order_items.order(:id).map do |item|
          item.as_json(only: %i[
            id dish_id quantity comment dish_name_snapshot portion_name_snapshot modifiers_snapshot nutrition_snapshot
          ])
        end
      )
    end
  end
end
