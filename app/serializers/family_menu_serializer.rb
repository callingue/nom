class FamilyMenuSerializer
  def initialize(family, management: false)
    @family = family
    @management = management
  end

  def as_json(*)
    categories = @family.categories.order(:sort_order, :id).to_a
    scope = Dish.where(category: categories)
    scope = scope.where(is_available: true) unless @management
    dishes = scope.order(:id).preload(:portions).to_a
    dishes_by_category = dishes.group_by(&:category_id)
    groups_by_dish = modifier_group_links(dishes).group_by(&:dish_id)

    payload = {
      family: @family.as_json(only: %i[ id name ]),
      categories: categories.map do |category|
        category.as_json(only: %i[ id name sort_order ]).merge(
          dishes: dishes_by_category.fetch(category.id, []).map do |dish|
            serialize_dish(dish, groups_by_dish.fetch(dish.id, []))
          end
        )
      end
    }
    if @management
      payload[:modifier_groups] = @family.modifier_groups.order(:id).preload(:modifier_options).map do |group|
        serialize_group(group)
      end
    end
    payload
  end

  private

  def modifier_group_links(dishes)
    DishModifierGroup.where(dish: dishes).joins(:modifier_group)
      .where(modifier_groups: { family_id: @family.id })
      .order(:sort_order, :id)
      .preload(modifier_group: :modifier_options)
  end

  def serialize_dish(dish, links)
    payload = dish.as_json(only: %i[ id name description photo_url weight_grams kcal protein fat carbs ]).merge(
      ingredients_list: dish.ingredients_list || [],
      portions: dish.portions.sort_by(&:id).map do |portion|
        portion.as_json(only: %i[ id name multiplier is_default ])
      end,
      modifier_groups: links.map { |link| serialize_modifier_group(link) }
    )
    payload[:is_available] = dish.is_available if @management
    payload
  end

  def serialize_modifier_group(link)
    serialize_group(link.modifier_group).merge(sort_order: link.sort_order)
  end

  def serialize_group(group)
    group.as_json(only: %i[ id name is_required is_multiple scales_with_portion ]).merge(
      options: group.modifier_options.sort_by(&:id).map do |option|
        option.as_json(only: %i[ id name weight_delta_grams kcal_delta protein_delta fat_delta carbs_delta ])
      end
    )
  end
end
