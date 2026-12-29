import { nutritionPanel } from "./dish.js";
import type { TranslationKey, Translator } from "./i18n.js";
import { totalNutrition } from "./nutrition.js";
import { cropStyle, dishPhoto } from "./photos.js";
import type { Family, Language, Menu, Order, OrderStatus } from "./types.js";
import { escapeHtml as h, icon } from "./ui.js";

const stages = ["pending", "cooking", "ready"] as const;
const stageDescriptions = ["pendingText", "cookingText", "readyText"] as const;
const banners: Record<Exclude<OrderStatus, "cancelled">, TranslationKey> = {
  pending: "pendingHero", cooking: "cookingHero", ready: "readyHero",
};

function badge(status: OrderStatus, t: Translator) {
  return `<span class="status-badge status-badge--${status}">
    ${icon(status === "ready" ? "check" : status === "cooking" ? "pot" : "orders")}${t(status)}</span>`;
}

function formatTime(date: string, language: Language) {
  return new Intl.DateTimeFormat(language, { dateStyle: "medium", timeStyle: "short" }).format(new Date(date));
}

export function orderList(orders: Order[], t: Translator, language: Language) {
  if (!orders.length) return `<section class="page-stack"><h1>${t("orders")}</h1>
    <div class="empty-state">${icon("orders")}<p>${t("emptyOrders")}</p>
    <button class="primary" data-action="menu">${t("backToMenu")}</button></div></section>`;
  return `<section class="page-stack">
    <div class="section-heading"><h1>${t("orders")}</h1>
      <button class="secondary" data-action="refresh-orders">${t("refresh")}</button></div>
    <div class="order-history">${orders.map((order) => `<button class="panel order-summary" data-order="${order.id}">
      <span class="order-summary__top"><strong>${t("orderNumber")}${order.id}</strong>${badge(order.status, t)}</span>
      <span class="order-summary__items">${h(order.items.map((item) => `${item.dish_name_snapshot} × ${item.quantity}`).join(" · "))}</span>
      <time datetime="${h(order.created_at)}">${h(formatTime(order.created_at, language))}</time>
    </button>`).join("")}</div></section>`;
}

export function orderView(order: Order, menu: Menu | undefined, family: Family, userId: number, busy: boolean, t: Translator, language: Language) {
  const nutrition = totalNutrition(order.items.map((item) => item.nutrition_snapshot));
  const partial = order.items.some((item) => typeof item.nutrition_snapshot.kcal !== "number");
  const dishPhotos = new Map(menu?.categories.flatMap((category) => category.dishes).map((dish) => [dish.id, dish.photo_url]));
  const status = order.status;
  const stage = status === "cancelled" ? -1 : stages.indexOf(status);
  const staff = family.role === "chef" || family.role === "admin";
  const action = staff && status === "pending" ? "take-order"
    : staff && status === "cooking" && order.chef_id === userId ? "finish-order" : null;

  return `<section class="order-detail">
    <div class="section-heading"><h1>${t("orderNumber")}${order.id}</h1>${badge(status, t)}</div>
    ${status !== "cancelled" ? `<div class="feature-banner"><h2>${t(banners[status])}</h2>
      <div class="feature-banner__art reference-crop" aria-hidden="true" style="${cropStyle([1516, 133, 216, 144])}"></div></div>
    <ol class="timeline">${stages.map((step, index) => `<li class="timeline__step
      ${index < stage || (stage === 2 && index === 2) ? " timeline__step--done" : ""}
      ${index === stage ? " timeline__step--current" : ""}" ${index === stage ? 'aria-current="step"' : ""}>
      <span class="timeline__marker">${index < stage || (stage === 2 && index === 2) ? icon("check") : ""}</span>
      <div><h2>${t(step)}</h2><p>${t(step === "ready" && stage < 2 ? "readySoon" : stageDescriptions[index])}</p></div>
    </li>`).join("")}</ol>` : ""}
    <div class="order-detail__items"><h2>${t("yourOrder")}</h2>
      <ul class="order-lines">${order.items.map((item) => {
        const description = [item.portion_name_snapshot, ...item.modifiers_snapshot].filter(Boolean).join(" · ");
        const snapshot = item.nutrition_snapshot;
        const meta = [
          snapshot.weight ? `${snapshot.weight} ${t("gram")}` : "",
          typeof snapshot.kcal === "number" ? `${snapshot.kcal} ${t("kcal")}` : "",
        ].filter(Boolean).join(" · ");
        return `<li class="order-line">
          ${dishPhoto({ name: item.dish_name_snapshot, photo_url: item.dish_id === null ? null : dishPhotos.get(item.dish_id) ?? null })}
          <div class="order-line__description"><h2>${h(item.dish_name_snapshot)}${item.quantity > 1 ? ` <small>× ${item.quantity}</small>` : ""}</h2>
          ${description ? `<p>${h(description)}</p>` : ""}${meta ? `<p>${meta}</p>` : ""}</div></li>`;
      }).join("")}</ul>
    </div>
    ${nutritionPanel(nutrition, t, language)}
    ${nutrition && partial ? `<p class="nutrition-note">${t("partialNutrition")}</p>` : ""}
    ${order.scheduled_for || order.comment ? `<div class="panel order-notes">
      ${order.scheduled_for ? `<p><b>${t("scheduled")}</b> ${h(formatTime(order.scheduled_for, language))}</p>` : ""}
      ${order.comment ? `<p><b>${t("chefNote")}</b> ${h(order.comment)}</p>` : ""}</div>` : ""}
    <div class="screen-actions">
      ${action ? `<button class="primary" data-action="${action}" ${busy ? "disabled" : ""}>
        ${busy ? t("savingStatus") : t(action === "take-order" ? "takeOrder" : "markReady")}</button>`
        : `<button class="primary" data-action="menu">${t("backToMenu")}</button>`}
    </div>
  </section>`;
}
