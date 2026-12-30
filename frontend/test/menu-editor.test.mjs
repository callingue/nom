import { deepEqual, equal } from "node:assert/strict";
import { test } from "node:test";
import { editorCollection, editorPayload } from "../../public/nom/js/menu-editor.js";

test("turns dish editor inputs into a typed menu payload", () => {
  const form = new FormData();
  form.set("name", "  Каша  ");
  form.set("category_id", "9");
  form.set("description", " ");
  form.set("ingredients_list", "Овсянка\n\n Молоко ");
  form.set("kcal", "0");
  form.set("protein", "5.2");
  form.append("modifier_group_ids", "8");
  form.append("modifier_group_ids", "3");

  deepEqual(editorPayload("dish", form), {
    name: "Каша", category_id: 9, description: null, photo_url: null,
    is_available: false, ingredients_list: ["Овсянка", "Молоко"], modifier_group_ids: [8, 3],
    kcal: 0, protein: 5.2, weight_grams: null, fat: null, carbs: null,
  });
});

test("uses the correct parent for a portion or option and keeps negative deltas", () => {
  equal(editorCollection({ kind: "portion", parent: 4, id: 2 }), "dishes/4/portions");
  equal(editorCollection({ kind: "option", parent: 5 }), "modifier_groups/5/options");
  const form = new FormData();
  form.set("name", "Sans sucre");
  form.set("kcal_delta", "-20");
  form.set("carbs_delta", "-5.5");
  deepEqual(editorPayload("option", form), {
    name: "Sans sucre", kcal_delta: -20, carbs_delta: -5.5, fat_delta: 0, protein_delta: 0, weight_delta_grams: 0,
  });
});
