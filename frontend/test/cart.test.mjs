import { deepEqual, equal } from "node:assert/strict";
import { test } from "node:test";
import { addCartLine, initialSelection, orderItems, resolveCart } from "../../public/nom/js/cart.js";

const dish = {
  id: 8, name: "Овсяная каша", photo_url: null, weight_grams: 100, kcal: 200,
  protein: "10.0", fat: null, carbs: null,
  portions: [{ id: 1, multiplier: "0.5" }, { id: 2, multiplier: "1.5", is_default: true }],
  modifier_groups: [],
};
const menu = { categories: [{ dishes: [dish] }] };

test("combines the same selections while sending only the selection IDs and quantity to Rails", () => {
  const cart = [];
  addCartLine(cart, dish, initialSelection(dish));
  addCartLine(cart, dish, initialSelection(dish));
  addCartLine(cart, dish, { portionId: 1, optionIds: [], quantity: 1 });

  deepEqual(orderItems(cart), [
    { dish_id: 8, portion_id: 2, modifier_option_ids: [], quantity: 2 },
    { dish_id: 8, portion_id: 1, modifier_option_ids: [], quantity: 1 },
  ]);
  equal(resolveCart(cart, menu)[0].nutrition.kcal, 600);
});

test("keeps unavailable selections visible in the cart without using them for totals", () => {
  const cart = [];
  addCartLine(cart, dish, initialSelection(dish));

  const unavailable = resolveCart(cart, { categories: [] })[0];
  equal(unavailable.line.name, dish.name);
  equal(unavailable.valid, false);
  equal(unavailable.nutrition, null);
});
