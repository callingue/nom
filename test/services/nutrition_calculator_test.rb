require "minitest/autorun"
require_relative "../../app/services/nutrition_calculator"

class NutritionCalculatorTest < Minitest::Test
  DishInput = Struct.new(:weight_grams, :kcal, :protein, :fat, :carbs)
  PortionInput = Struct.new(:multiplier)
  GroupInput = Struct.new(:scales_with_portion?)
  OptionInput = Struct.new(
    :modifier_group, :weight_delta_grams, :kcal_delta, :protein_delta, :fat_delta, :carbs_delta
  )

  def test_scales_only_the_selected_deltas_then_applies_quantity
    dish = DishInput.new(100, 200, "10.1".to_d, 2, nil)
    portion = PortionInput.new("1.5".to_d)
    scaled = OptionInput.new(GroupInput.new(true), 10, 40, "0.2".to_d, 0, 0)
    fixed = OptionInput.new(GroupInput.new(false), 10, 30, "1.2".to_d, 0, 0)

    result = NutritionCalculator.call(
      dish: dish, portion: portion, options: [ scaled, fixed ], quantity: 2
    )

    assert_equal({ weight: 350, kcal: 780, protein: 33.3, fat: 6.0, carbs: 0.0 }, result)
  end

  def test_returns_empty_snapshot_when_calories_are_missing
    dish = DishInput.new(100, nil, 10, 2, 20)

    assert_equal({}, NutritionCalculator.call(dish: dish))
  end

  def test_uses_the_default_portion_and_clamps_negative_results
    dish = DishInput.new(100, 20, "5.24".to_d, nil, nil)
    fixed = OptionInput.new(GroupInput.new(false), 0, -30, 0, 0, 0)

    result = NutritionCalculator.call(dish: dish, options: [ fixed ])

    assert_equal({ weight: 100, kcal: 0, protein: 5.2, fat: 0.0, carbs: 0.0 }, result)
  end
end
