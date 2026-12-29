module Orders
  class ChangeStatus
    class NotFound < StandardError; end
    class Forbidden < StandardError; end
    class InvalidStatus < StandardError; end
    class Conflict < StandardError; end

    def initialize(family_id:, order_id:, actor:, status:)
      @family_id = family_id
      @order_id = order_id
      @actor = actor
      @status = status
    end

    def call
      Order.transaction do
        membership = @actor.family_members.lock("FOR SHARE").find_by(family_id: @family_id)
        raise NotFound unless membership
        raise Forbidden unless membership.manages_orders?

        order = Order.lock.find_by(family_id: membership.family_id, id: @order_id)
        raise NotFound unless order

        case @status
        when "cooking"
          raise Conflict unless order.pending?

          order.update!(status: :cooking, chef: @actor)
        when "ready"
          raise Conflict unless order.cooking?
          raise Forbidden unless order.chef_id == @actor.id

          order.update!(status: :ready)
          ActiveRecord.after_all_transactions_commit { NotifyCustomerJob.perform_later(order.id) }
        else
          raise InvalidStatus
        end

        order
      end
    end
  end
end
