module Api
  class OrdersController < AuthenticatedController
    def index
      membership = current_user.family_members.find_by(family_id: request.path_parameters.fetch(:family_id))
      return head :not_found unless membership

      orders = Order.where(family_id: membership.family_id)
      orders = orders.where(customer: current_user) unless membership.manages_orders?
      orders = orders.order(created_at: :desc, id: :desc).preload(:order_items)

      render json: { orders: orders.map { |order| OrderSerializer.new(order).as_json } }
    end

    def create
      body = request.request_parameters
      order = Orders::Create.new(
        family_id: request.path_parameters.fetch(:family_id),
        customer: current_user,
        items: body["items"],
        comment: body["comment"],
        scheduled_for: body["scheduled_for"]
      ).call

      render json: { order: OrderSerializer.new(order).as_json }, status: :created
    rescue Orders::Create::FamilyUnavailable
      head :not_found
    rescue Orders::Create::InvalidOrder => error
      render json: { error: { code: error.code, item_index: error.item_index }.compact }, status: :unprocessable_content
    end
  end
end
