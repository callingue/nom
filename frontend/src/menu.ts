import type { Dish, Menu } from "./types.js";
import type { Translator } from "./i18n.js";
import { cropStyle, dishPhoto } from "./photos.js";
import { escapeHtml as h, icon } from "./ui.js";

export function dishMeta(dish: Dish, t: Translator) {
  return [
    dish.weight_grams === null ? "" : `${dish.weight_grams} ${t("gram")}`,
    dish.kcal === null ? "" : `${dish.kcal} ${t("kcal")}`,
  ].filter(Boolean).join(" · ");
}

export function menuResults(menu: Menu, category: number | null, query: string, t: Translator) {
  const search = query.trim().toLocaleLowerCase();
  const dishes = menu.categories.filter((entry) => category === null || entry.id === category)
    .flatMap((entry) => entry.dishes)
    .filter((dish) => !search || [dish.name, dish.description, ...dish.ingredients_list]
      .some((value) => value?.toLocaleLowerCase().includes(search)));
  if (!dishes.length) {
    return `<p class="empty-state">${t(menu.categories.some((entry) => entry.dishes.length) ? "noDishes" : "emptyMenu")}</p>`;
  }
  return `<div class="dish-grid">${dishes.map((dish) => `<button class="dish-card" data-dish="${dish.id}">
    ${dishPhoto(dish)}<div class="dish-card__caption"><h2>${h(dish.name)}</h2>
    ${dishMeta(dish, t) ? `<p>${dishMeta(dish, t)}</p>` : ""}</div>
    <span class="dish-card__plus">${icon("plus")}</span>
  </button>`).join("")}</div>`;
}

export function menuView(menu: Menu, category: number | null, query: string, t: Translator) {
  return `<section class="menu-view">
    <label class="search">${icon("search")}<input type="search" id="dish-search" aria-label="${t("findDish")}"
      placeholder="${t("findDish")}" value="${h(query)}" autocomplete="off"></label>
    <div class="category-picker">
      <button data-category="all" aria-pressed="${category === null}">${t("all")}</button>
      ${menu.categories.map((entry) => `<button data-category="${entry.id}" aria-pressed="${category === entry.id}">${h(entry.name)}</button>`).join("")}
    </div>
    <div class="feature-banner"><h1>${t("heroMenu")}</h1>
      <div class="feature-banner__art reference-crop" aria-hidden="true" style="${cropStyle([207, 220, 216, 150])}"></div>
    </div>
    <div id="menu-results" aria-live="polite">${menuResults(menu, category, query, t)}</div>
  </section>`;
}
