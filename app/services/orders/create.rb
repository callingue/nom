require "time"

module Orders
  class Create
    class FamilyUnavailable < StandardError; end

    class InvalidOrder < StandardError
      attr_reader :code, :item_index

      def initialize(code, item_index: nil)
        @code = code
        @item_index = item_index
        super(code.to_s)
      end
    end

    MAX_QUANTITY = 2_147_483_647

    def initialize(family_id:, customer:, items:, comment: nil, scheduled_for: nil)
      @family_id = family_id
      @customer = customer
      @items = items
      @comment = comment
      @scheduled_for = scheduled_for
    end

    def call
      Order.transaction(requires_new: true) do
        membership = @customer.family_members.find_by(family_id: @family_id)
        raise FamilyUnavailable unless membership
        raise InvalidOrder.new(:invalid_items) unless @items.is_a?(Array) && @items.any?

        order = Order.create!(
          family: membership.family,
          customer: @customer,
          comment: validated_comment(@comment),
          scheduled_for: parsed_scheduled_for
        )

        @items.each_with_index { |attributes, index| create_item!(order, attributes, index) }

        ActiveRecord.after_all_transactions_commit do
          order.family.family_members.chef.pluck(:user_id).each do |chef_id|
            NotifyChefJob.perform_later(order.id, chef_id)
          end
        end

        order
      end
    end

    private

    def create_item!(order, attributes, index)
      raise InvalidOrder.new(:invalid_item) unless attributes.is_a?(Hash)

      attributes = attributes.with_indifferent_access
      quantity = attributes.fetch(:quantity, 1)
      unless quantity.is_a?(Integer) && quantity.between?(1, MAX_QUANTITY)
        raise InvalidOrder.new(:invalid_quantity)
      end

      dish = find_dish(order.family_id, attributes[:dish_id])
      portion = find_portion(dish, attributes[:portion_id])
      options = selected_options(dish, order.family_id, attributes.fetch(:modifier_option_ids, []))

      order.order_items.create!(
        dish: dish,
        quantity: quantity,
        dish_name_snapshot: dish.name,
        portion_name_snapshot: portion&.name,
        modifiers_snapshot: options.map(&:name),
        nutrition_snapshot: NutritionCalculator.call(dish: dish, portion: portion, options: options, quantity: quantity),
        comment: validated_comment(attributes[:comment])
      )
    rescue InvalidOrder => error
      raise InvalidOrder.new(error.code, item_index: index)
    end

    def find_dish(family_id, dish_id)
      raise InvalidOrder.new(:invalid_dish) unless dish_id.is_a?(Integer) && dish_id.positive?

      dish = Dish.joins(:category).where(categories: { family_id: family_id }).find_by(id: dish_id)
      raise InvalidOrder.new(:invalid_dish) unless dish
      raise InvalidOrder.new(:dish_unavailable) unless dish.is_available?

      dish
    end

    def find_portion(dish, portion_id)
      if portion_id.nil?
        raise InvalidOrder.new(:portion_required) if dish.portions.exists?

        return
      end

      raise InvalidOrder.new(:invalid_portion) unless portion_id.is_a?(Integer) && portion_id.positive?

      dish.portions.find_by(id: portion_id) || raise(InvalidOrder.new(:invalid_portion))
    end

    def selected_options(dish, family_id, option_ids)
      unless option_ids.is_a?(Array) && option_ids.all? { |id| id.is_a?(Integer) && id.positive? } &&
          option_ids.uniq.size == option_ids.size
        raise InvalidOrder.new(:invalid_modifier_option_ids)
      end

      groups = dish.modifier_groups.where(family_id: family_id).preload(:modifier_options).to_a
      options_by_id = groups.flat_map(&:modifier_options).index_by(&:id)
      options = option_ids.map { |id| options_by_id[id] || raise(InvalidOrder.new(:invalid_modifier_option)) }
      counts = options.map(&:modifier_group_id).tally

      groups.each do |group|
        count = counts.fetch(group.id, 0)
        raise InvalidOrder.new(:required_modifier_missing) if group.is_required? && count.zero?
        raise InvalidOrder.new(:too_many_modifier_options) if !group.is_multiple? && count > 1
      end

      options
    end

    def validated_comment(value)
      return if value.nil?
      return value if value.is_a?(String) && !value.include?("\0")

      raise InvalidOrder.new(:invalid_comment)
    end

    def parsed_scheduled_for
      return if @scheduled_for.nil?
      raise InvalidOrder.new(:invalid_scheduled_for) unless @scheduled_for.is_a?(String)

      Time.iso8601(@scheduled_for)
    rescue ArgumentError
      raise InvalidOrder.new(:invalid_scheduled_for)
    end
  end
end
