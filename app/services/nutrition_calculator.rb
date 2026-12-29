require "bigdecimal/util"

module NutritionCalculator
  METRICS = {
    weight: [ :weight_grams, :weight_delta_grams ],
    kcal: [ :kcal, :kcal_delta ],
    protein: [ :protein, :protein_delta ],
    fat: [ :fat, :fat_delta ],
    carbs: [ :carbs, :carbs_delta ]
  }.freeze

  def self.call(dish:, portion: nil, options: [], quantity: 1)
    return {} if dish.kcal.nil?

    multiplier = (portion&.multiplier || 1).to_d
    scaled_options, fixed_options = options.partition do |option|
      option.modifier_group.scales_with_portion?
    end

    METRICS.to_h do |metric, (base_attribute, delta_attribute)|
      base = (dish.public_send(base_attribute) || 0).to_d
      scaled_delta = scaled_options.sum { |option| option.public_send(delta_attribute).to_d }
      fixed_delta = fixed_options.sum { |option| option.public_send(delta_attribute).to_d }

      total = ((base + scaled_delta) * multiplier + fixed_delta) * quantity
      total = [ total, 0 ].max

      rounded = if metric == :weight || metric == :kcal
        total.round
      else
        total.round(1).to_f
      end

      [ metric, rounded ]
    end
  end
end
