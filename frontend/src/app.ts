import { Api, ApiError } from "./api.js";
import { addCartLine, initialSelection, MAX_QUANTITY, orderItems, readCart, resolveCart, writeCart } from "./cart.js";
import type { CartLine, DishSelection } from "./cart.js";
import { checkoutView, initialCheckout } from "./checkout.js";
import { dishView } from "./dish.js";
import { detectLanguage, setLanguage, translator } from "./i18n.js";
import type { TranslationKey } from "./i18n.js";
import { menuResults, menuView as renderMenu } from "./menu.js";
import { MenuManager } from "./menu-manager.js";
import { validSelection } from "./nutrition.js";
import { orderList, orderView } from "./orders.js";
import type { Dish, Family, Language, Menu, Order, User } from "./types.js";
import { escapeHtml as h, icon, readStorage, safePhoto, writeStorage } from "./ui.js";

const root = document.querySelector<HTMLElement>("#app")!;
const telegram = window.Telegram?.WebApp;
const api = new Api(telegram?.initData ?? "");
let language = detectLanguage(telegram?.initDataUnsafe?.user?.language_code);
let t = translator(language);

let user: User | undefined;
let families: Family[] = [];
let family: Family | undefined;
let screen: "menu" | "profile" | "dish" | "cart" | "orders" | "order" | "manage" = "menu";
let phase: "loading" | "outside" | "error" | "ready" = "loading";
let notice: TranslationKey | undefined;
let formBusy = false;
let menu: Menu | undefined;
let menuLoading = false;
let menuError = false;
let menuRequest = 0;
let category: number | null = null;
let query = "";
let activeDish: Dish | undefined;
let draft: DishSelection | undefined;
let cart: CartLine[] = [];
let checkout = initialCheckout();
let placingOrder = false;
let cartErrorIndex: number | undefined;
let orders: Order[] = [];
let ordersLoading = false;
let ordersError = false;
let ordersRequest = 0;
let activeOrderId: number | undefined;
let orderBack: "menu" | "orders" = "orders";
let changingStatus = false;
let menuIsStale = false;
const menuManager = new MenuManager(api, () => { if (screen === "manage") render(); }, () => { menuIsStale = true; });

function chooseLanguage(next: Language) {
  language = next;
  t = translator(next);
  setLanguage(next);
  render();
}

function languagePicker() {
  return `<div class="language" aria-label="${t("language")}">
    <button data-language="ru" aria-pressed="${language === "ru"}" lang="ru">Русский</button>
    <button data-language="en" aria-pressed="${language === "en"}" lang="en">English</button>
  </div>`;
}

function avatar() {
  const photo = safePhoto(user?.avatar_url);
  const initial = h(user?.first_name.trim().at(0)?.toLocaleUpperCase() ?? "N");
  return `<span class="avatar">${initial}${photo ? `<img src="${photo}" alt="" referrerpolicy="no-referrer">` : ""}</span>`;
}

function header() {
  if (screen === "dish" || screen === "cart" || screen === "order" || screen === "manage") return `<header class="topbar topbar--detail">
    <button class="icon-button" data-action="back" aria-label="${t("back")}">${icon("back")}</button>
    <button class="wordmark" data-action="menu" aria-label="NOM">nom</button>
  </header>`;
  return `<header class="topbar">
    <button class="wordmark" data-action="menu" aria-label="NOM">nom</button>
    <button class="kitchen" data-action="profile" aria-label="${t("chooseFamily")}">
      ${icon("family")} <span>${h(family?.name ?? t("kitchen"))}</span> ${icon("down")}
    </button>
    <button class="avatar-button" data-action="profile" aria-label="${t("profile")}">${avatar()}</button>
  </header>`;
}

function bottomNav() {
  const count = cart.reduce((total, line) => total + line.quantity, 0);
  return `<nav class="bottom-nav" aria-label="NOM">
    <button data-action="menu" aria-current="${screen === "menu" ? "page" : "false"}">${icon("home")}<span>${t("menu")}</span></button>
    <button data-action="orders" aria-current="${screen === "orders" || screen === "order" ? "page" : "false"}">${icon("orders")}<span>${t("orders")}</span></button>
    <button data-action="profile" aria-current="${screen === "profile" ? "page" : "false"}">${icon("profile")}<span>${t("profile")}</span></button>
    <button class="nav-cart" data-action="cart" aria-label="${t("cart")} ${count}">
      ${icon("cart")}${count ? `<b aria-hidden="true">${count > 99 ? "99+" : count}</b>` : ""}<span>${t("cart")}</span></button>
  </nav>`;
}

function familyForms() {
  return `<div class="family-forms">
    <form class="panel" data-form="create-family">
      <label for="family-name">${t("familyName")}</label>
      <input id="family-name" name="name" required autocomplete="off">
      <button class="primary" ${formBusy ? "disabled" : ""}>${t("newFamily")}</button>
    </form>
    <form class="panel" data-form="join-family">
      <label for="invite-code">${t("inviteCode")}</label>
      <input id="invite-code" name="code" required autocomplete="off" autocapitalize="off" spellcheck="false">
      <button class="secondary" ${formBusy ? "disabled" : ""}>${t("joinFamily")}</button>
    </form>
  </div>`;
}

function profileView() {
  const invite = family?.invite_url ?? family?.invite_code;
  return `<section class="page-stack">
    <div class="profile-heading">${avatar()}<h1>${h(user?.first_name ?? t("profile"))}</h1></div>
    ${languagePicker()}
    ${families.length ? `<section class="panel family-list">
      <h2>${t("chooseFamily")}</h2>
      ${families.map((entry) => `<button data-family="${entry.id}" class="family-row" aria-pressed="${family?.id === entry.id}">
        <span>${h(entry.name)}</span><small>${t(entry.role)}</small>${family?.id === entry.id ? icon("check") : icon("family")}
      </button>`).join("")}
    </section>` : ""}
    ${invite ? `<section class="panel invite-panel">
      <h2>${t("invite")}</h2>
      <div class="invite-value"><input aria-label="${t("inviteCode")}" value="${h(invite)}" readonly>
      <button class="secondary" data-action="copy-invite">${t("copy")}</button></div>
    </section>` : ""}
    ${familyForms()}
  </section>`;
}

function menuView() {
  if (!family) return `<section class="page-stack"><div class="welcome"><span class="wordmark">nom</span><h1>${t("welcome")}</h1>
    <p>${t("welcomeText")}</p></div>${familyForms()}</section>`;
  if (menuLoading) return `<p class="empty-state" role="status">${t("loadingMenu")}</p>`;
  if (menuError || !menu) return `<div class="empty-state"><p>${t("networkError")}</p>
    <button class="secondary" data-action="retry-menu">${t("retry")}</button></div>`;
  const toolbar = canManageMenu() ? `<div class="manage-toolbar"><button class="secondary" data-action="manage">
    ${icon("edit")}${t("manageMenu")}</button></div>` : "";
  return toolbar + renderMenu(menu, category, query, t);
}

function canManageMenu() { return family?.role === "chef" || family?.role === "admin"; }

function ordersView() {
  if (!family) return `<div class="empty-state"><p>${t("welcomeText")}</p>
    <button class="primary" data-action="profile">${t("chooseFamily")}</button></div>`;
  const order = orders.find((entry) => entry.id === activeOrderId);
  if (screen === "order" && order && user) return orderView(order, menu, family, user.id, changingStatus, t, language);
  if (ordersLoading) return `<p class="empty-state" role="status">${t("loadingOrders")}</p>`;
  if (ordersError || screen === "order") return `<div class="empty-state"><p>${t(ordersError ? "networkError" : "orderMissing")}</p>
    <button class="secondary" data-action="refresh-orders">${t("retry")}</button></div>`;
  return orderList(orders, t, language);
}

function render() {
  if (phase === "loading") {
    root.innerHTML = `<div class="splash" role="status" aria-label="${t("loading")}">
      <div class="splash__art"></div><span class="splash__loader" aria-hidden="true"></span></div>`;
    return;
  }
  if (phase !== "ready") {
    root.innerHTML = `<main class="shell gate"><span class="wordmark">nom</span>
      <h1>${phase === "outside" ? t("openTelegram") : t(notice ?? "networkError")}</h1>
      ${phase === "outside" ? `<p>${t("openTelegramText")}</p>` : `<button class="primary" data-action="retry">${t("retry")}</button>`}
      ${languagePicker()}</main>`;
    return;
  }
  root.innerHTML = `<div class="shell">${header()}
    <main class="content" id="main">
      ${notice ? `<p class="notice" role="status">${t(notice)}</p>` : ""}
      ${screen === "manage" ? menuManager.view(t)
        : screen === "profile" ? profileView() : screen === "cart" ? checkoutView(cart, menu, checkout, placingOrder, cartErrorIndex, t, language)
        : screen === "orders" || screen === "order" ? ordersView()
        : screen === "dish" && activeDish && draft
        ? dishView(activeDish, draft, t, language) : menuView()}
    </main>${screen === "dish" || screen === "cart" || screen === "manage" ? "" : bottomNav()}</div>`;
  if (screen === "dish" || screen === "cart" || screen === "order" || screen === "manage") telegram?.BackButton?.show();
  else telegram?.BackButton?.hide();
}

async function selectFamily(selected?: Family) {
  family = selected;
  menuManager.reset();
  category = null;
  query = "";
  activeDish = undefined;
  draft = undefined;
  cart = selected && user ? readCart(user.id, selected.id) : [];
  checkout = initialCheckout();
  cartErrorIndex = undefined;
  activeOrderId = undefined;
  orders = [];
  ordersLoading = false;
  ordersError = false;
  ordersRequest++;
  if (selected && user) writeStorage(`nom.family.${user.id}`, String(selected.id));
  await loadMenu();
}

function saveCart() {
  if (user && family) writeCart(user.id, family.id, cart);
}

async function submitOrder() {
  if (!user || !family || placingOrder || !cart.length || resolveCart(cart, menu).some((entry) => !entry.valid)) return;
  const customerId = user.id;
  const familyId = family.id;
  const scheduled = checkout.timing === "later" ? new Date(checkout.scheduledLocal) : null;
  if (scheduled && (!Number.isFinite(scheduled.getTime()) || scheduled.getTime() <= Date.now())) {
    notice = "invalidTime";
    render();
    return;
  }
  const payload = {
    items: orderItems(cart),
    scheduled_for: scheduled?.toISOString() ?? null,
    comment: checkout.comment.trim() || null,
  };
  placingOrder = true;
  notice = undefined;
  cartErrorIndex = undefined;
  render();
  try {
    const { order } = await api.placeOrder(familyId, payload);
    writeCart(customerId, familyId, []);
    if (family?.id === familyId) {
      cart = [];
      checkout = initialCheckout();
      screen = "order";
      orderBack = "menu";
      activeOrderId = order.id;
      orders = [order, ...orders.filter((entry) => entry.id !== order.id)];
    }
  } catch (error) {
    if (family?.id === familyId) {
      if (error instanceof ApiError && error.status === 401) notice = "expired";
      else if (error instanceof ApiError && error.status === 422) {
        notice = "orderRejected";
        cartErrorIndex = error.itemIndex;
      } else notice = "orderUncertain";
    }
  } finally {
    placingOrder = false;
    render();
    window.scrollTo(0, 0);
  }
}

async function loadOrders(inBackground = false) {
  if (!family || ordersLoading || changingStatus) return;
  const request = ++ordersRequest;
  ordersLoading = true;
  if (!inBackground) render();
  let changed = false;
  try {
    const result = await api.orders(family.id);
    if (request === ordersRequest) {
      changed = JSON.stringify(result.orders) !== JSON.stringify(orders) || ordersError;
      orders = result.orders;
      ordersError = false;
    }
  } catch (error) {
    if (request === ordersRequest && !inBackground) {
      ordersError = true;
      showError(error);
    }
  } finally {
    if (request === ordersRequest) {
      ordersLoading = false;
      if ((screen === "order" || screen === "orders") && (!inBackground || changed)) render();
    }
  }
}

async function changeOrderStatus(status: "cooking" | "ready") {
  if (!family || activeOrderId === undefined || changingStatus) return;
  const familyId = family.id;
  changingStatus = true;
  ordersLoading = false;
  ordersRequest++;
  notice = undefined;
  render();
  let refresh = false;
  try {
    const result = await api.changeOrderStatus(familyId, activeOrderId, status);
    if (family?.id === familyId) {
      orders = orders.map((order) => order.id === result.order.id ? result.order : order);
    }
  } catch (error) {
    if (family?.id === familyId) {
      if (error instanceof ApiError && error.status === 409) {
        notice = "statusConflict";
        refresh = true;
      } else if (error instanceof ApiError && error.status === 403) notice = "orderForbidden";
      else showError(error);
    }
  } finally {
    changingStatus = false;
    if (refresh) void loadOrders();
    render();
  }
}

function goBack() {
  if (screen === "manage" && menuManager.back()) return;
  const returningToOrders = screen === "order" && orderBack === "orders";
  screen = returningToOrders ? "orders" : "menu";
  notice = undefined;
  render();
  if (returningToOrders) void loadOrders(true);
  else if (menuIsStale) void loadMenu();
  window.scrollTo(0, 0);
}

async function loadMenu() {
  menuIsStale = false;
  const request = ++menuRequest;
  const selected = family;
  menu = undefined;
  menuError = false;
  menuLoading = Boolean(selected);
  if (!selected) return;
  if (phase === "ready") render();
  try {
    const result = await api.menu(selected.id);
    if (request === menuRequest) menu = result;
  } catch {
    if (request === menuRequest) menuError = true;
  } finally {
    if (request === menuRequest) {
      menuLoading = false;
      if (phase === "ready") render();
    }
  }
}

function showError(error: unknown, invitation = false) {
  notice = error instanceof ApiError && error.status === 401 ? "expired"
    : invitation && error instanceof ApiError && [404, 422].includes(error.status) ? "badInvite"
    : error instanceof ApiError && error.code === "invalid_family_name" ? "invalidFamilyName"
    : "networkError";
}

async function boot() {
  phase = "loading";
  notice = undefined;
  screen = "menu";
  render();
  if (!telegram?.initData) {
    phase = "outside";
    render();
    return;
  }
  try {
    user = await api.login();
    const code = telegram.initDataUnsafe?.start_param ?? new URLSearchParams(location.search).get("tgWebAppStartParam");
    let joined: Family | undefined;
    if (code) {
      try { joined = (await api.joinFamily(code)).family; } catch (error) { showError(error, true); }
    }
    families = (await api.families()).families;
    const savedId = readStorage(`nom.family.${user.id}`);
    await selectFamily(families.find((entry) => entry.id === joined?.id) ??
      families.find((entry) => String(entry.id) === savedId) ?? families[0]);
    phase = "ready";
  } catch (error) {
    phase = "error";
    showError(error);
  }
  render();
}

root.addEventListener("input", (event) => {
  const input = event.target as HTMLInputElement;
  if (input.form?.dataset.form === "checkout") {
    if (input.name === "comment") checkout.comment = input.value;
    else if (input.name === "scheduled") checkout.scheduledLocal = input.value;
    return;
  }
  if (input.id !== "dish-search" || !menu) return;
  query = input.value;
  root.querySelector("#menu-results")!.innerHTML = menuResults(menu, category, query, t);
});

root.addEventListener("error", (event) => {
  const image = event.target;
  if (image instanceof HTMLImageElement && image.closest(".photo, .avatar")) image.remove();
}, true);

root.addEventListener("change", (event) => {
  const input = event.target as HTMLInputElement;
  if (input.form?.dataset.form === "checkout" && input.name === "timing") {
    checkout.timing = input.value === "later" ? "later" : "asap";
    render();
    root.querySelector<HTMLInputElement>(`[name="timing"][value="${checkout.timing}"]`)?.focus({ preventScroll: true });
    return;
  }
  if (!activeDish || !draft || screen !== "dish") return;
  if (input.dataset.portion) draft.portionId = Number(input.dataset.portion);
  else if (input.dataset.group && input.dataset.option) {
    const group = activeDish.modifier_groups.find((entry) => entry.id === Number(input.dataset.group));
    if (!group) return;
    const optionId = Number(input.dataset.option);
    if (group.is_multiple) {
      draft.optionIds = draft.optionIds.filter((id) => id !== optionId);
      if (input.checked) draft.optionIds.push(optionId);
    } else {
      draft.optionIds = draft.optionIds.filter((id) => !group.options.some((option) => option.id === id));
      if (input.dataset.option !== "none") draft.optionIds.push(optionId);
    }
  } else return;
  const focused = input.id;
  render();
  document.getElementById(focused)?.focus({ preventScroll: true });
});

root.addEventListener("click", async (event) => {
  const manageButton = (event.target as Element).closest<HTMLButtonElement>("[data-manager]");
  if (screen === "manage" && manageButton) {
    await menuManager.click(manageButton);
    return;
  }
  const target = (event.target as Element).closest<HTMLElement>("[data-action],[data-language],[data-family],[data-category],[data-dish],[data-order]");
  if (!target) return;
  const nextLanguage = target.dataset.language;
  if (nextLanguage === "ru" || nextLanguage === "en") { chooseLanguage(nextLanguage); return; }
  if (target.dataset.dish) {
    activeDish = menu?.categories.flatMap((entry) => entry.dishes).find((dish) => dish.id === Number(target.dataset.dish));
    if (!activeDish) return;
    draft = initialSelection(activeDish);
    screen = "dish";
    notice = undefined;
    render();
    window.scrollTo(0, 0);
    return;
  }
  if (target.dataset.order) {
    activeOrderId = Number(target.dataset.order);
    orderBack = "orders";
    screen = "order";
    notice = undefined;
    render();
    window.scrollTo(0, 0);
    return;
  }
  if (target.dataset.category) {
    category = target.dataset.category === "all" ? null : Number(target.dataset.category);
    const results = root.querySelector("#menu-results");
    if (menu && results) {
      root.querySelectorAll<HTMLElement>("[data-category]").forEach((button) => {
        button.setAttribute("aria-pressed", String(button === target));
      });
      results.innerHTML = menuResults(menu, category, query, t);
    }
    return;
  }
  if (target.dataset.family) {
    screen = "menu";
    notice = undefined;
    void selectFamily(families.find((entry) => entry.id === Number(target.dataset.family)));
    window.scrollTo(0, 0);
    return;
  }
  switch (target.dataset.action) {
    case "retry": await boot(); break;
    case "retry-menu": void loadMenu(); break;
    case "back": goBack(); break;
    case "manage":
      if (family && canManageMenu()) {
        screen = "manage";
        notice = undefined;
        menuManager.open(family.id);
        window.scrollTo(0, 0);
      }
      break;
    case "orders":
      screen = "orders";
      notice = undefined;
      render();
      void loadOrders();
      window.scrollTo(0, 0);
      break;
    case "refresh-orders":
      notice = undefined;
      void loadOrders();
      break;
    case "take-order": void changeOrderStatus("cooking"); break;
    case "finish-order": void changeOrderStatus("ready"); break;
    case "dish-minus":
    case "dish-plus":
      if (draft) {
        draft.quantity = Math.max(1, Math.min(MAX_QUANTITY, draft.quantity + (target.dataset.action === "dish-plus" ? 1 : -1)));
        render();
        root.querySelector<HTMLElement>(`[data-action="${target.dataset.action}"]`)?.focus({ preventScroll: true });
      }
      break;
    case "add-dish":
      if (!placingOrder && activeDish && draft && family && user && validSelection(activeDish, draft.portionId, draft.optionIds)) {
        addCartLine(cart, activeDish, draft);
        saveCart();
        notice = "addedToCart";
        screen = "menu";
        render();
        window.scrollTo(0, 0);
      }
      break;
    case "cart":
      screen = "cart";
      notice = undefined;
      cartErrorIndex = undefined;
      render();
      window.scrollTo(0, 0);
      break;
    case "cart-minus":
    case "cart-plus": {
      const index = Number(target.dataset.line);
      const line = cart[index];
      if (!line || placingOrder) break;
      const next = line.quantity + (target.dataset.action === "cart-plus" ? 1 : -1);
      if (next === 0) cart.splice(index, 1);
      else line.quantity = Math.min(MAX_QUANTITY, next);
      saveCart();
      cartErrorIndex = undefined;
      render();
      break;
    }
    case "profile":
    case "menu":
      screen = target.dataset.action;
      notice = undefined;
      render();
      if (screen === "menu" && menuIsStale) void loadMenu();
      window.scrollTo(0, 0);
      break;
    case "copy-invite": {
      const invite = family?.invite_url ?? family?.invite_code;
      if (!invite) return;
      try {
        await navigator.clipboard.writeText(invite);
        notice = "copied";
        render();
      } catch {
        root.querySelector<HTMLInputElement>(".invite-value input")?.select();
      }
      break;
    }
  }
});

root.addEventListener("submit", async (event) => {
  const form = event.target as HTMLFormElement;
  const formName = form.dataset.form;
  if (formName === "menu-editor" && screen === "manage") {
    event.preventDefault();
    await menuManager.submit(form, t);
    return;
  }
  if (formName === "checkout") {
    event.preventDefault();
    await submitOrder();
    return;
  }
  if (formName !== "create-family" && formName !== "join-family") return;
  event.preventDefault();
  if (formBusy) return;
  const data = new FormData(form);
  formBusy = true;
  const submit = form.querySelector<HTMLButtonElement>("button")!;
  submit.disabled = true;
  try {
    const result = formName === "create-family"
      ? await api.createFamily(String(data.get("name")).trim())
      : await api.joinFamily(String(data.get("code")).trim());
    families = [...families.filter((entry) => entry.id !== result.family.id), result.family]
      .sort((left, right) => left.id - right.id);
    screen = formName === "create-family" ? "profile" : "menu";
    notice = undefined;
    void selectFamily(result.family);
  } catch (error) {
    showError(error, formName === "join-family");
    root.querySelector(".notice")?.remove();
    if (form.isConnected) {
      const message = document.createElement("p");
      message.className = "notice";
      message.setAttribute("role", "alert");
      message.textContent = t(notice ?? "networkError");
      form.prepend(message);
    }
  } finally {
    formBusy = false;
    submit.disabled = false;
    root.querySelectorAll<HTMLButtonElement>(".family-forms button").forEach((button) => { button.disabled = false; });
  }
});

setLanguage(language);
telegram?.ready();
telegram?.expand();
if (telegram?.isVersionAtLeast?.("6.9") !== false) {
  telegram?.setHeaderColor?.("#FAF7F2");
  telegram?.setBackgroundColor?.("#FAF7F2");
}
telegram?.BackButton?.onClick(goBack);
window.setInterval(() => {
  if (phase === "ready" && !document.hidden && (screen === "orders" || screen === "order")) void loadOrders(true);
}, 8_000);
void boot();
