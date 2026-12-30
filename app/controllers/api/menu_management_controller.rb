module Api
  class MenuManagementController < AuthenticatedController
    CATEGORY_FIELDS = { name: :text, sort_order: :integer }.freeze
    DISH_FIELDS = {
      name: :text, category_id: :id, description: :optional_text, ingredients_list: :texts, photo_url: :photo_url,
      is_available: :boolean, weight_grams: :optional_nonnegative_integer, kcal: :optional_nonnegative_integer,
      protein: :optional_nonnegative_decimal, fat: :optional_nonnegative_decimal, carbs: :optional_nonnegative_decimal,
      modifier_group_ids: :ids
    }.freeze
    PORTION_FIELDS = { name: :text, multiplier: :multiplier, is_default: :boolean }.freeze
    GROUP_FIELDS = { name: :text, is_required: :boolean, is_multiple: :boolean, scales_with_portion: :boolean }.freeze
    OPTION_FIELDS = {
      name: :text, weight_delta_grams: :integer, kcal_delta: :integer,
      protein_delta: :decimal, fat_delta: :decimal, carbs_delta: :decimal
    }.freeze

    before_action :load_managed_family

    rescue_from ActiveRecord::RecordNotFound, with: :record_not_found
    rescue_from ActiveRecord::RecordInvalid, with: :invalid_record
    rescue_from Catalog::Attributes::Invalid, with: :invalid_attributes

    def show
      render json: FamilyMenuSerializer.new(@family, management: true)
    end

    def create_category
      save_record(@family.categories.build, CATEGORY_FIELDS)
    end

    def update_category
      save_record(@family.categories.find(params[:id]), CATEGORY_FIELDS)
    end

    def create_dish
      save_dish(Dish.new)
    end

    def update_dish
      save_dish(family_dishes.find(params[:id]))
    end

    def create_portion
      dish = family_dishes.find(params[:dish_id])
      save_portion(dish, dish.portions.build)
    end

    def update_portion
      dish = family_dishes.find(params[:dish_id])
      save_portion(dish, dish.portions.find(params[:id]))
    end

    def create_group
      save_record(@family.modifier_groups.build, GROUP_FIELDS)
    end

    def update_group
      save_record(@family.modifier_groups.find(params[:id]), GROUP_FIELDS)
    end

    def create_option
      group = @family.modifier_groups.find(params[:group_id])
      save_record(group.modifier_options.build, OPTION_FIELDS)
    end

    def update_option
      group = @family.modifier_groups.find(params[:group_id])
      save_record(group.modifier_options.find(params[:id]), OPTION_FIELDS)
    end

    private

    def load_managed_family
      membership = current_user.family_members.includes(:family).find_by(family_id: params[:family_id])
      return head :not_found unless membership
      return head :forbidden unless membership.chef? || membership.admin?

      @family = membership.family
    end

    def family_dishes
      Dish.joins(:category).where(categories: { family_id: @family.id })
    end

    def attributes(fields)
      Catalog::Attributes.new(request.request_parameters).pick(fields)
    end

    def save_record(record, fields)
      status = record.new_record? ? :created : :ok
      record.update!(attributes(fields))
      render json: { id: record.id }, status: status
    end

    def save_dish(dish)
      values = attributes(DISH_FIELDS)
      status = dish.new_record? ? :created : :ok
      group_ids = values.delete(:modifier_group_ids)
      category_id = values.delete(:category_id)
      raise Catalog::Attributes::Invalid.new(:category_id) if dish.new_record? && !category_id

      Dish.transaction do
        dish.lock! if dish.persisted?
        dish.category = @family.categories.find(category_id) if category_id
        dish.update!(values)
        replace_group_links(dish, group_ids) if group_ids
      end

      render json: { id: dish.id }, status: status
    end

    def replace_group_links(dish, group_ids)
      groups = @family.modifier_groups.find(group_ids)
      dish.dish_modifier_groups.where.not(modifier_group_id: group_ids).delete_all
      groups.each_with_index do |group, index|
        link = dish.dish_modifier_groups.find_or_initialize_by(modifier_group: group)
        link.update!(sort_order: index)
      end
    end

    def save_portion(dish, portion)
      values = attributes(PORTION_FIELDS)
      status = portion.new_record? ? :created : :ok
      dish.with_lock do
        portion.reload if portion.persisted?
        if values[:is_default]
          dish.portions.where.not(id: portion.id).where(is_default: true).update_all(is_default: false)
        end
        portion.update!(values)
      end
      render json: { id: portion.id }, status: status
    end

    def record_not_found
      head :not_found
    end

    def invalid_record(error)
      render json: { error: { code: "invalid_menu_attributes", field: error.record.errors.attribute_names.first } },
        status: :unprocessable_content
    end

    def invalid_attributes(error)
      render json: { error: { code: "invalid_menu_attributes", field: error.field } }, status: :unprocessable_content
    end
  end
end
