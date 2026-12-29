import type { Decimal, Dish, ModifierGroup, ModifierOption, Portion } from "./types.js";

export type Nutrition = { weight: number; kcal: number; protein: number; fat: number; carbs: number };
export type SelectedOption = { group: ModifierGroup; option: ModifierOption };

const metrics = [
  ["weight", "weight_grams", "weight_delta_grams", 1],
  ["kcal", "kcal", "kcal_delta", 1],
  ["protein", "protein", "protein_delta", 10],
  ["fat", "fat", "fat_delta", 10],
  ["carbs", "carbs", "carbs_delta", 10],
] as const;

function units(value: Decimal | null, precision: number) {
  return Math.round(Number(value ?? 0) * precision);
}

export function selectedOptions(dish: Dish, ids: number[]): SelectedOption[] {
  const selected = new Set(ids);
  return dish.modifier_groups.flatMap((group) => group.options
    .filter((option) => selected.has(option.id)).map((option) => ({ group, option })));
}

export function validSelection(dish: Dish, portionId: number | null, optionIds: number[]) {
  if (dish.portions.length ? !dish.portions.some((portion) => portion.id === portionId) : portionId !== null) return false;
  const options = selectedOptions(dish, optionIds);
  if (options.length !== optionIds.length) return false;
  return dish.modifier_groups.every((group) => {
    const count = options.filter((selected) => selected.group.id === group.id).length;
    return (!group.is_required || count > 0) && (group.is_multiple || count <= 1);
  });
}

export function calculateNutrition(
  dish: Dish, portion: Portion | undefined, options: SelectedOption[], quantity: number,
): Nutrition | null {
  if (dish.kcal === null) return null;
  const multiplier = units(portion?.multiplier ?? 1, 100);
  const totals: Nutrition = { weight: 0, kcal: 0, protein: 0, fat: 0, carbs: 0 };

  // The Rails columns use whole grams and kcal, tenths for macros, and a hundredth-based multiplier.
  for (const [metric, baseField, deltaField, precision] of metrics) {
    let scaled = units(dish[baseField], precision);
    let fixed = 0;
    for (const { group, option } of options) {
      const delta = units(option[deltaField], precision);
      if (group.scales_with_portion) scaled += delta;
      else fixed += delta;
    }
    const total = Math.max(0, (scaled * multiplier + fixed * 100) * quantity);
    totals[metric] = Math.round(total / 100) / precision;
  }
  return totals;
}

export function totalNutrition(values: Array<Partial<Nutrition> | null>): Nutrition | null {
  const known = values.filter((value) => typeof value?.kcal === "number");
  if (!known.length) return null;
  const totals: Nutrition = { weight: 0, kcal: 0, protein: 0, fat: 0, carbs: 0 };
  for (const [metric, , , precision] of metrics) {
    totals[metric] = known.reduce((sum, value) => sum + units(value?.[metric] ?? 0, precision), 0) / precision;
  }
  return totals;
}
