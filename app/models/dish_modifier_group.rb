class DishModifierGroup < ApplicationRecord
  belongs_to :dish
  belongs_to :modifier_group

  validate :modifier_group_matches_dish_family

  private

  def modifier_group_matches_dish_family
    return if dish&.category.nil? || modifier_group.nil?

    if dish.category.family_id != modifier_group.family_id
      errors.add(:modifier_group, "must belong to the same family as the dish")
    end
  end
end
