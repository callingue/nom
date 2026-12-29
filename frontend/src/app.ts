import { Api, ApiError } from "./api.js";
import { detectLanguage, setLanguage, translator } from "./i18n.js";
import type { Family, Language, User } from "./types.js";
import { escapeHtml as h, icon, readStorage, safePhoto, writeStorage } from "./ui.js";

const root = document.querySelector<HTMLElement>("#app")!;
const telegram = window.Telegram?.WebApp;
const api = new Api(telegram?.initData ?? "");
let language = detectLanguage(telegram?.initDataUnsafe?.user?.language_code);
let t = translator(language);

let user: User | undefined;
let families: Family[] = [];
let family: Family | undefined;
let screen: "menu" | "profile" = "menu";
let phase: "loading" | "outside" | "error" | "ready" = "loading";
let notice = "";
let formBusy = false;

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
  return `<span class="avatar">${photo ? `<img src="${photo}" alt="" referrerpolicy="no-referrer">` : initial}</span>`;
}

function header() {
  return `<header class="topbar">
    <button class="wordmark" data-action="menu" aria-label="NOM">nom</button>
    <button class="kitchen" data-action="profile" aria-label="${t("chooseFamily")}">
      ${icon("family")} <span>${h(family?.name ?? t("kitchen"))}</span> ${icon("down")}
    </button>
    <button class="avatar-button" data-action="profile" aria-label="${t("profile")}">${avatar()}</button>
  </header>`;
}

function bottomNav() {
  return `<nav class="bottom-nav" aria-label="NOM">
    <button data-action="menu" aria-current="${screen === "menu" ? "page" : "false"}">${icon("home")}<span>${t("menu")}</span></button>
    <button data-action="profile" aria-current="${screen === "profile" ? "page" : "false"}">${icon("profile")}<span>${t("profile")}</span></button>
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
  return family
    ? `<section class="panel"><h1>${h(family.name)}</h1></section>`
    : `<section class="page-stack"><div class="welcome"><span class="wordmark">nom</span><h1>${t("welcome")}</h1>
      <p>${t("welcomeText")}</p></div>${familyForms()}</section>`;
}

function render() {
  if (phase === "loading") {
    root.innerHTML = `<div class="splash" role="status" aria-label="${t("loading")}">
      <div class="splash__art"></div><span class="splash__loader" aria-hidden="true"></span></div>`;
    return;
  }
  if (phase !== "ready") {
    root.innerHTML = `<main class="shell gate"><span class="wordmark">nom</span>
      <h1>${phase === "outside" ? t("openTelegram") : h(notice)}</h1>
      ${phase === "outside" ? `<p>${t("openTelegramText")}</p>` : `<button class="primary" data-action="retry">${t("retry")}</button>`}
      ${languagePicker()}</main>`;
    return;
  }
  root.innerHTML = `<div class="shell">${header()}
    <main class="content" id="main">
      ${notice ? `<p class="notice" role="status">${h(notice)}</p>` : ""}
      ${screen === "profile" ? profileView() : menuView()}
    </main>${bottomNav()}</div>`;
}

function selectFamily(selected?: Family) {
  family = selected;
  if (selected && user) writeStorage(`nom.family.${user.id}`, String(selected.id));
}

function showError(error: unknown, invitation = false) {
  notice = error instanceof ApiError && error.status === 401 ? t("expired")
    : invitation && error instanceof ApiError && error.status === 404 ? t("badInvite")
    : t("networkError");
}

async function boot() {
  phase = "loading";
  notice = "";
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
    selectFamily(families.find((entry) => entry.id === joined?.id) ??
      families.find((entry) => String(entry.id) === savedId) ?? families[0]);
    phase = "ready";
  } catch (error) {
    phase = "error";
    showError(error);
  }
  render();
}

root.addEventListener("click", async (event) => {
  const target = (event.target as Element).closest<HTMLElement>("[data-action],[data-language],[data-family]");
  if (!target) return;
  const nextLanguage = target.dataset.language;
  if (nextLanguage === "ru" || nextLanguage === "en") { chooseLanguage(nextLanguage); return; }
  if (target.dataset.family) {
    selectFamily(families.find((entry) => entry.id === Number(target.dataset.family)));
    screen = "menu";
    notice = "";
    render();
    window.scrollTo(0, 0);
    return;
  }
  switch (target.dataset.action) {
    case "retry": await boot(); break;
    case "profile":
    case "menu":
      screen = target.dataset.action;
      notice = "";
      render();
      window.scrollTo(0, 0);
      break;
    case "copy-invite": {
      const invite = family?.invite_url ?? family?.invite_code;
      if (!invite) return;
      try {
        await navigator.clipboard.writeText(invite);
        notice = t("copied");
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
    selectFamily(result.family);
    screen = formName === "create-family" ? "profile" : "menu";
    notice = "";
    render();
  } catch (error) {
    showError(error, formName === "join-family");
    root.querySelector(".notice")?.remove();
    if (form.isConnected) {
      const message = document.createElement("p");
      message.className = "notice";
      message.setAttribute("role", "alert");
      message.textContent = notice;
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
telegram?.setHeaderColor?.("#FAF7F2");
telegram?.setBackgroundColor?.("#FAF7F2");
void boot();
