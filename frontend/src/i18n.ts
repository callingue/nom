import type { Language } from "./types.js";
import { readStorage, writeStorage } from "./ui.js";

const en = {
  loading: "Loading NOM", menu: "Menu", orders: "Orders", profile: "Profile", cart: "Cart",
  kitchen: "Our kitchen", chooseFamily: "Choose a kitchen", newFamily: "Create a family",
  joinFamily: "Join a family", familyName: "Family name", inviteCode: "Invitation code",
  welcome: "Your family kitchen", welcomeText: "Create a family or join one with an invitation code.",
  openTelegram: "Open NOM in Telegram", openTelegramText: "NOM uses your Telegram profile to sign you in.",
  retry: "Try again", networkError: "Unable to load. Please try again.",
  expired: "Open NOM again from Telegram to refresh your session.",
  badInvite: "This invitation code was not found.", invite: "Invite family",
  copied: "Copied", copy: "Copy", language: "Language", back: "Back", close: "Close",
  member: "Member", chef: "Chef", admin: "Admin",
  findDish: "Find a dish", all: "All", heroMenu: "What’s cooking?",
  emptyMenu: "The menu is empty for now.", noDishes: "No dishes found.",
  kcal: "kcal", gram: "g", loadingMenu: "Loading menu…",
  nutrition: "Nutrition", protein: "Protein", fat: "Fat", carbs: "Carbs", portion: "Portion",
  required: "Required", none: "None", noOptions: "No options available.", selectOptions: "Choose the required options.",
  quantity: "Quantity", increase: "Increase quantity", decrease: "Decrease quantity",
  addToCart: "Add to order", addedToCart: "Added to your order.",
};

const ru: Record<keyof typeof en, string> = {
  loading: "Загрузка NOM", menu: "Меню", orders: "Заказы", profile: "Профиль", cart: "Корзина",
  kitchen: "Наша кухня", chooseFamily: "Выбрать кухню", newFamily: "Создать семью",
  joinFamily: "Вступить в семью", familyName: "Название семьи", inviteCode: "Код приглашения",
  welcome: "Ваша семейная кухня", welcomeText: "Создайте семью или вступите по коду приглашения.",
  openTelegram: "Откройте NOM в Telegram", openTelegramText: "Для входа NOM использует ваш профиль Telegram.",
  retry: "Попробовать снова", networkError: "Не удалось загрузить данные. Попробуйте ещё раз.",
  expired: "Откройте NOM из Telegram заново, чтобы обновить сеанс.",
  badInvite: "Код приглашения не найден.", invite: "Пригласить в семью",
  copied: "Скопировано", copy: "Копировать", language: "Язык", back: "Назад", close: "Закрыть",
  member: "Участник", chef: "Повар", admin: "Администратор",
  findDish: "Найти блюдо", all: "Все", heroMenu: "Что готовим?",
  emptyMenu: "В меню пока нет блюд.", noDishes: "Блюда не найдены.",
  kcal: "ккал", gram: "г", loadingMenu: "Загружаем меню…",
  nutrition: "КБЖУ", protein: "Белки", fat: "Жиры", carbs: "Углеводы", portion: "Порция",
  required: "Обязательно", none: "Без добавки", noOptions: "Нет доступных добавок.", selectOptions: "Выберите обязательные добавки.",
  quantity: "Количество", increase: "Увеличить количество", decrease: "Уменьшить количество",
  addToCart: "Добавить в заказ", addedToCart: "Добавлено в заказ.",
};

export function detectLanguage(preferred?: string): Language {
  const saved = readStorage("nom.language");
  if (saved === "ru" || saved === "en") return saved;
  return (preferred ?? navigator.language).toLowerCase().startsWith("ru") ? "ru" : "en";
}

export function setLanguage(language: Language) {
  writeStorage("nom.language", language);
  document.documentElement.lang = language;
}

export type TranslationKey = keyof typeof en;
export function translator(language: Language) {
  const messages = language === "ru" ? ru : en;
  return (key: TranslationKey) => messages[key];
}
export type Translator = ReturnType<typeof translator>;
