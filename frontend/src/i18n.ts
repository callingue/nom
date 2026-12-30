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
  invalidFamilyName: "Enter a family name.",
  copied: "Copied", copy: "Copy", language: "Language", back: "Back", close: "Close",
  member: "Member", chef: "Chef", admin: "Admin",
  findDish: "Find a dish", all: "All", heroMenu: "What’s cooking?",
  emptyMenu: "The menu is empty for now.", noDishes: "No dishes found.",
  kcal: "kcal", gram: "g", loadingMenu: "Loading menu…",
  nutrition: "Nutrition", protein: "Protein", fat: "Fat", carbs: "Carbs", portion: "Portion",
  required: "Required", none: "None", noOptions: "No options available.", selectOptions: "Choose the required options.",
  quantity: "Quantity", increase: "Increase quantity", decrease: "Decrease quantity",
  addToCart: "Add to order", addedToCart: "Added to your order.",
  yourOrder: "Your order", emptyCart: "Your cart is empty.", backToMenu: "Back to menu",
  itemChanged: "This selection is no longer available. Remove and add it again.",
  partialNutrition: "Nutrition totals include the items with available data.",
  whenToCook: "When to cook?", asap: "As soon as possible", chooseTime: "Choose a time",
  chefNote: "Note for the chef", optional: "(optional)", notePlaceholder: "E.g. no nuts, less sweet",
  placeOrder: "Place order", placingOrder: "Placing order…", orderPlaced: "Order placed.",
  invalidTime: "Choose a time in the future.",
  orderRejected: "The order could not be placed. Review your selections.",
  orderUncertain: "The order could not be confirmed. Check your orders before trying again.",
  orderNumber: "Order #", pending: "Order received", cooking: "Cooking", ready: "Ready", cancelled: "Cancelled",
  pendingText: "We’ve got your order.", cookingText: "Your dishes are being prepared.",
  readyText: "Your order is ready.", readySoon: "Your order will be ready soon.",
  pendingHero: "Order received!", cookingHero: "Your chef is on it!", readyHero: "Time to eat!",
  emptyOrders: "No orders yet.", loadingOrders: "Loading orders…", orderMissing: "This order is no longer available.",
  takeOrder: "Start cooking", markReady: "Mark as ready", statusConflict: "The order has changed. Its latest status is shown below.",
  orderForbidden: "This action is unavailable for your role.", savingStatus: "Updating order…",
  scheduled: "Scheduled for", created: "Placed", refresh: "Refresh",
  manageMenu: "Manage menu", categories: "Categories & dishes", modifierGroups: "Modifier groups",
  addCategory: "Add category", editCategory: "Edit category", addDish: "Add dish", editDish: "Edit dish",
  addGroup: "Add group", editGroup: "Edit modifier group", addPortion: "Add portion", editPortion: "Edit portion",
  addOption: "Add option", editOption: "Edit option", name: "Name", sortOrder: "Sort order",
  description: "Description", ingredients: "Ingredients (one per line)", photoUrl: "Photo URL",
  category: "Category", weight: "Weight", portions: "Portions", options: "Options", multiplier: "Multiplier",
  defaultPortion: "Default portion", multipleOptions: "Allow multiple selections", scaleOptions: "Scale with portion size",
  requiredGroup: "Require a selection", nutritionDeltas: "Nutrition changes per option",
  available: "Available", hidden: "Hidden", showDish: "Show in menu", hideDish: "Hide from menu",
  save: "Save", saved: "Saved", saving: "Saving…", manageForbidden: "Only chefs and admins can edit this menu.",
  invalidMenuFields: "Check the highlighted field and try again.", noCategories: "Add a category to start building your menu.",
  noModifierGroups: "Create a group to offer add-ons or choices.",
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
  invalidFamilyName: "Введите название семьи.",
  copied: "Скопировано", copy: "Копировать", language: "Язык", back: "Назад", close: "Закрыть",
  member: "Участник", chef: "Повар", admin: "Администратор",
  findDish: "Найти блюдо", all: "Все", heroMenu: "Что готовим?",
  emptyMenu: "В меню пока нет блюд.", noDishes: "Блюда не найдены.",
  kcal: "ккал", gram: "г", loadingMenu: "Загружаем меню…",
  nutrition: "КБЖУ", protein: "Белки", fat: "Жиры", carbs: "Углеводы", portion: "Порция",
  required: "Обязательно", none: "Без добавки", noOptions: "Нет доступных добавок.", selectOptions: "Выберите обязательные добавки.",
  quantity: "Количество", increase: "Увеличить количество", decrease: "Уменьшить количество",
  addToCart: "Добавить в заказ", addedToCart: "Добавлено в заказ.",
  yourOrder: "Ваш заказ", emptyCart: "Корзина пока пуста.", backToMenu: "Вернуться в меню",
  itemChanged: "Этот вариант больше недоступен. Удалите позицию и добавьте её заново.",
  partialNutrition: "В итог включены позиции, для которых есть данные о КБЖУ.",
  whenToCook: "Когда приготовить?", asap: "Как можно скорее", chooseTime: "Выбрать время",
  chefNote: "Комментарий повару", optional: "(необязательно)", notePlaceholder: "Например, без орехов или менее сладко",
  placeOrder: "Оформить заказ", placingOrder: "Оформляем заказ…", orderPlaced: "Заказ оформлен.",
  invalidTime: "Выберите время в будущем.",
  orderRejected: "Заказ не принят. Проверьте выбранные позиции.",
  orderUncertain: "Не удалось подтвердить заказ. Проверьте список заказов перед повторной отправкой.",
  orderNumber: "Заказ №", pending: "Заказ принят", cooking: "Готовится", ready: "Готов", cancelled: "Отменён",
  pendingText: "Мы получили ваш заказ.", cookingText: "Повар уже готовит ваши блюда.",
  readyText: "Заказ можно забирать.", readySoon: "Скоро ваш заказ будет готов.",
  pendingHero: "Заказ принят!", cookingHero: "Повар уже готовит!", readyHero: "К столу!",
  emptyOrders: "Заказов пока нет.", loadingOrders: "Загружаем заказы…", orderMissing: "Этот заказ больше недоступен.",
  takeOrder: "Взять в работу", markReady: "Отметить готовым", statusConflict: "Статус заказа изменился. Ниже показано актуальное состояние.",
  orderForbidden: "У вашей роли нет доступа к этому действию.", savingStatus: "Обновляем заказ…",
  scheduled: "Ко времени", created: "Оформлен", refresh: "Обновить",
  manageMenu: "Управление меню", categories: "Категории и блюда", modifierGroups: "Группы модификаторов",
  addCategory: "Добавить категорию", editCategory: "Редактировать категорию", addDish: "Добавить блюдо", editDish: "Редактировать блюдо",
  addGroup: "Добавить группу", editGroup: "Редактировать группу", addPortion: "Добавить порцию", editPortion: "Редактировать порцию",
  addOption: "Добавить опцию", editOption: "Редактировать опцию", name: "Название", sortOrder: "Порядок",
  description: "Описание", ingredients: "Ингредиенты (по одному на строку)", photoUrl: "Ссылка на фото",
  category: "Категория", weight: "Вес", portions: "Порции", options: "Опции", multiplier: "Множитель",
  defaultPortion: "Порция по умолчанию", multipleOptions: "Разрешить несколько опций", scaleOptions: "Масштабировать вместе с порцией",
  requiredGroup: "Обязательный выбор", nutritionDeltas: "Изменение КБЖУ на опцию",
  available: "Доступно", hidden: "Скрыто", showDish: "Показать в меню", hideDish: "Скрыть из меню",
  save: "Сохранить", saved: "Сохранено", saving: "Сохраняем…", manageForbidden: "Право редактировать меню есть у повара и администратора.",
  invalidMenuFields: "Проверьте выделенное поле и попробуйте ещё раз.", noCategories: "Добавьте первую категорию меню.",
  noModifierGroups: "Создайте группу, чтобы предложить добавки или варианты.",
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
