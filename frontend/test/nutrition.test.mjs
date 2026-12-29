import { deepEqual, equal } from "node:assert/strict";
import { test } from "node:test";
import { calculateNutrition, selectedOptions, totalNutrition, validSelection } from "../../public/nom/js/nutrition.js";

const portion = { id: 8, multiplier: "1.50" };
const option = (id, kcal, protein, weight) => ({
  id, kcal_delta: kcal, protein_delta: protein, weight_delta_grams: weight, fat_delta: 0, carbs_delta: 0,
});
const dish = {
  weight_grams: 100, kcal: 200, protein: "10.1", fat: "2.0", carbs: null,
  portions: [portion],
  modifier_groups: [
    { id: 2, is_required: true, is_multiple: false, scales_with_portion: true, options: [option(4, 40, "0.2", 10), option(6, 0, 0, 0)] },
    { id: 3, is_required: false, is_multiple: true, scales_with_portion: false, options: [option(5, 30, "1.2", 10)] },
  ],
};

test("matches Rails for scaled and fixed deltas, decimal rounding and quantity", () => {
  deepEqual(calculateNutrition(dish, portion, selectedOptions(dish, [4, 5]), 2), {
    weight: 350, kcal: 780, protein: 33.3, fat: 6, carbs: 0,
  });
  equal(calculateNutrition({ ...dish, protein: "0.7" }, portion, [], 1).protein, 1.1);
});

test("keeps missing calorie data separate from a real zero and clamps negative totals", () => {
  equal(calculateNutrition({ ...dish, kcal: null }, portion, [], 1), null);
  equal(calculateNutrition({ ...dish, kcal: 5 }, undefined, [
    { group: dish.modifier_groups[1], option: option(1, -8, 0, 0) },
  ], 1).kcal, 0);
  equal(totalNutrition([null]), null);
  equal(totalNutrition([{ kcal: 0 }, null]).kcal, 0);
});

test("requires eligible portions and modifier options", () => {
  equal(validSelection(dish, 8, [4, 5]), true);
  equal(validSelection(dish, 8, [5]), false);
  equal(validSelection(dish, 8, [4, 6]), false);
  equal(validSelection(dish, 8, [4, 4]), false);
  equal(validSelection(dish, 8, [4, 99]), false);
  equal(validSelection(dish, null, [4]), false);
});
