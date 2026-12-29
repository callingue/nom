import type { DishSelection } from "./cart.js";
import { MAX_QUANTITY } from "./cart.js";
import type { Translator } from "./i18n.js";
import { calculateNutrition, selectedOptions, validSelection } from "./nutrition.js";
import type { Nutrition } from "./nutrition.js";
import { dishPhoto } from "./photos.js";
import type { Dish, Language } from "./types.js";
import { escapeHtml as h, icon } from "./ui.js";

export function nutritionPanel(nutrition: Nutrition | null, t: Translator, language: Language, showWeight = false) {
  if (!nutrition) return "";
  const number = new Intl.NumberFormat(language, { maximumFractionDigits: 1 });
  return `<div class="nutrition" aria-label="${t("nutrition")}">
    <strong>${number.format(nutrition.kcal)} <small>${t("kcal")}</small></strong>
    ${(["protein", "fat", "carbs"] as const).map((metric) => `<div><span>${t(metric)}</span>
      <b>${number.format(nutrition[metric])} ${t("gram")}</b></div>`).join("")}
    ${showWeight && nutrition.weight > 0 ? `<span class="nutrition__weight">${number.format(nutrition.weight)} ${t("gram")}</span>` : ""}
  </div>`;
}

export function stepper(quantity: number, scope: "dish" | "cart", t: Translator, line?: number) {
  const index = line === undefined ? "" : ` data-line="${line}"`;
  return `<div class="stepper">
    <button data-action="${scope}-minus"${index} aria-label="${t("decrease")}" ${scope === "dish" && quantity === 1 ? "disabled" : ""}>${icon("minus")}</button>
    <output>${quantity}</output>
    <button data-action="${scope}-plus"${index} aria-label="${t("increase")}" ${quantity >= MAX_QUANTITY ? "disabled" : ""}>${icon("plus")}</button>
  </div>`;
}

export function dishView(dish: Dish, draft: DishSelection, t: Translator, language: Language) {
  const portion = dish.portions.find((entry) => entry.id === draft.portionId);
  const valid = validSelection(dish, draft.portionId, draft.optionIds);
  return `<section class="dish-view">
    ${dishPhoto(dish, true)}
    <div class="dish-intro"><h1>${h(dish.name)}</h1>${dish.description ? `<p>${h(dish.description)}</p>` : ""}</div>
    ${dish.ingredients_list.length ? `<ul class="ingredient-tags">${dish.ingredients_list.map((name) =>
      `<li>${icon("leaf")}${h(name)}</li>`).join("")}</ul>` : ""}
    ${dish.portions.length ? `<fieldset class="choices"><legend>${t("portion")}</legend>
      <div class="choice-strip">${dish.portions.map((entry) => `<label class="choice">
        <input type="radio" name="portion" id="portion-${entry.id}" data-portion="${entry.id}" ${portion?.id === entry.id ? "checked" : ""}>
        <span>${h(entry.name)}</span></label>`).join("")}</div></fieldset>` : ""}
    ${dish.modifier_groups.map((group) => `<fieldset class="choices"><legend>${h(group.name)}
      ${group.is_required ? `<small>${t("required")}</small>` : ""}</legend><div class="choice-strip choice-strip--options">
        ${!group.is_required && !group.is_multiple ? `<label class="choice"><input type="radio" id="option-none-${group.id}"
          name="group-${group.id}" data-group="${group.id}" data-option="none"
          ${group.options.some((option) => draft.optionIds.includes(option.id)) ? "" : "checked"}><span>${t("none")}</span></label>` : ""}
        ${group.options.map((option) => `<label class="choice"><input type="${group.is_multiple ? "checkbox" : "radio"}"
          name="group-${group.id}" id="option-${option.id}" data-group="${group.id}" data-option="${option.id}"
          ${draft.optionIds.includes(option.id) ? "checked" : ""}><span>${h(option.name)}</span></label>`).join("")}
        ${!group.options.length && group.is_required ? `<p>${t("noOptions")}</p>` : ""}
      </div></fieldset>`).join("")}
    ${nutritionPanel(calculateNutrition(dish, portion, selectedOptions(dish, draft.optionIds), draft.quantity), t, language, true)}
    <div class="quantity-row"><h2>${t("quantity")}</h2>${stepper(draft.quantity, "dish", t)}</div>
    <div class="screen-actions">
      ${!valid ? `<small>${t("selectOptions")}</small>` : ""}
      <button class="primary" data-action="add-dish" ${valid ? "" : "disabled"}>${t("addToCart")}</button>
    </div>
  </section>`;
}
