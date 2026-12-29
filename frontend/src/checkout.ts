import { resolveCart } from "./cart.js";
import type { CartLine } from "./cart.js";
import { nutritionPanel, stepper } from "./dish.js";
import type { Translator } from "./i18n.js";
import { totalNutrition } from "./nutrition.js";
import { dishPhoto } from "./photos.js";
import type { Language, Menu } from "./types.js";
import { escapeHtml as h, icon } from "./ui.js";

export interface Checkout {
  timing: "asap" | "later";
  scheduledLocal: string;
  comment: string;
}

export function initialCheckout(): Checkout {
  return { timing: "asap", scheduledLocal: "", comment: "" };
}

export function checkoutView(
  cart: CartLine[], menu: Menu | undefined, details: Checkout, busy: boolean,
  errorIndex: number | undefined, t: Translator, language: Language,
) {
  if (!cart.length) return `<section class="page-stack"><h1>${t("yourOrder")}</h1>
    <div class="empty-state">${icon("cart")}<p>${t("emptyCart")}</p>
    <button class="primary" data-action="menu">${t("backToMenu")}</button></div></section>`;
  const resolved = resolveCart(cart, menu);
  const nutrition = totalNutrition(resolved.map((entry) => entry.nutrition));
  const incomplete = resolved.some((entry) => !entry.nutrition);
  const valid = resolved.every((entry) => entry.valid);
  return `<section class="checkout"><h1>${t("yourOrder")}</h1>
    <ul class="order-lines">${resolved.map(({ line, dish, portion, options, nutrition: itemNutrition, valid: itemValid }, index) => {
      const title = dish?.name ?? line.name;
      const details = [portion?.name, ...options.map(({ option }) => option.name)].filter(Boolean).join(" · ");
      const meta = itemNutrition ? `${itemNutrition.weight ? `${itemNutrition.weight} ${t("gram")} · ` : ""}${itemNutrition.kcal} ${t("kcal")}` : "";
      return `<li class="order-line${errorIndex === index || !itemValid ? " order-line--invalid" : ""}">
        ${dishPhoto({ name: title, photo_url: dish?.photo_url ?? line.photoUrl })}
        <div class="order-line__description"><h2>${h(title)}</h2>
        ${details ? `<p>${h(details)}</p>` : ""}${meta ? `<p>${meta}</p>` : ""}
        ${!itemValid ? `<p class="line-error">${t("itemChanged")}</p>` : ""}</div>
        ${stepper(line.quantity, "cart", t, index)}
      </li>`;
    }).join("")}</ul>
    ${nutritionPanel(nutrition, t, language)}
    ${nutrition && incomplete ? `<p class="nutrition-note">${t("partialNutrition")}</p>` : ""}
    <form class="checkout-form" data-form="checkout">
      <fieldset class="choices"><legend>${t("whenToCook")}</legend>
        <label class="choice checkout-choice">
          <input type="radio" name="timing" value="asap" ${details.timing === "asap" ? "checked" : ""} ${busy ? "disabled" : ""}>
          <span>${t("asap")}</span>
        </label>
        <label class="choice checkout-choice">
          <input type="radio" name="timing" value="later" ${details.timing === "later" ? "checked" : ""} ${busy ? "disabled" : ""}>
          <span>${t("chooseTime")}</span>${icon("calendar")}
        </label>
        ${details.timing === "later" ? `<label class="time-field"><span>${t("chooseTime")}</span>
          <input type="datetime-local" name="scheduled" required value="${h(details.scheduledLocal)}" ${busy ? "disabled" : ""}></label>` : ""}
      </fieldset>
      <label class="comment-field"><span>${t("chefNote")} <small>${t("optional")}</small></span>
        <textarea name="comment" rows="3" placeholder="${t("notePlaceholder")}" ${busy ? "disabled" : ""}>${h(details.comment)}</textarea>
      </label>
      <div class="screen-actions"><button class="primary" ${busy || !valid ? "disabled" : ""}>
        ${busy ? t("placingOrder") : t("placeOrder")}</button></div>
    </form>
  </section>`;
}
