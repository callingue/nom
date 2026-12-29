import { calculateNutrition, selectedOptions, validSelection } from "./nutrition.js";
import type { Dish, Menu, OrderItemInput } from "./types.js";
import { readStorage, writeStorage } from "./ui.js";

export const MAX_QUANTITY = 99;

export interface CartLine {
  dishId: number;
  portionId: number | null;
  optionIds: number[];
  quantity: number;
  name: string;
  photoUrl: string | null;
}

export interface DishSelection {
  portionId: number | null;
  optionIds: number[];
  quantity: number;
}

export function initialSelection(dish: Dish): DishSelection {
  return { portionId: (dish.portions.find((portion) => portion.is_default) ?? dish.portions[0])?.id ?? null,
    optionIds: [], quantity: 1 };
}

function positiveInt(value: unknown): value is number {
  return Number.isSafeInteger(value) && (value as number) > 0;
}

export function readCart(userId: number, familyId: number): CartLine[] {
  try {
    const records: unknown = JSON.parse(readStorage(`nom.cart.${userId}.${familyId}`) ?? "[]");
    if (!Array.isArray(records)) return [];
    return records.filter((line): line is CartLine => line && positiveInt(line.dishId)
      && (line.portionId === null || positiveInt(line.portionId))
      && Array.isArray(line.optionIds) && line.optionIds.every(positiveInt)
      && positiveInt(line.quantity) && line.quantity <= MAX_QUANTITY
      && typeof line.name === "string" && (line.photoUrl === null || typeof line.photoUrl === "string"));
  } catch {
    return [];
  }
}

export function writeCart(userId: number, familyId: number, lines: CartLine[]) {
  writeStorage(`nom.cart.${userId}.${familyId}`, JSON.stringify(lines));
}

export function addCartLine(lines: CartLine[], dish: Dish, selection: DishSelection) {
  const optionIds = [...selection.optionIds].sort((a, b) => a - b);
  const existing = lines.find((line) => line.dishId === dish.id && line.portionId === selection.portionId
    && line.optionIds.length === optionIds.length && line.optionIds.every((id, index) => id === optionIds[index]));
  if (existing) existing.quantity = Math.min(MAX_QUANTITY, existing.quantity + selection.quantity);
  else lines.push({ ...selection, optionIds, dishId: dish.id, name: dish.name, photoUrl: dish.photo_url });
}

export function resolveCart(lines: CartLine[], menu?: Menu) {
  const dishes = new Map(menu?.categories.flatMap((category) => category.dishes).map((dish) => [dish.id, dish]));

  return lines.map((line) => {
    const dish = dishes.get(line.dishId);
    const portion = dish?.portions.find((entry) => entry.id === line.portionId);
    const options = dish ? selectedOptions(dish, line.optionIds) : [];
    const valid = Boolean(dish && validSelection(dish, line.portionId, line.optionIds));

    return {
      line, dish, valid, portion, options,
      nutrition: valid && dish ? calculateNutrition(dish, portion, options, line.quantity) : null,
    };
  });
}

export function orderItems(lines: CartLine[]): OrderItemInput[] {
  return lines.map(({ dishId, portionId, optionIds, quantity }) => ({
    dish_id: dishId, portion_id: portionId, modifier_option_ids: optionIds, quantity,
  }));
}
