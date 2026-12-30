import type { TranslationKey, Translator } from "./i18n.js";
import type { ManagedDish, ManagedMenu } from "./types.js";
import { escapeHtml as h, icon } from "./ui.js";

export type EditKind = "category" | "dish" | "portion" | "group" | "option";
export type MenuEditor = { kind: EditKind; id?: number; parent?: number };

const headings: Record<EditKind, [TranslationKey, TranslationKey]> = {
  category: ["addCategory", "editCategory"], dish: ["addDish", "editDish"], portion: ["addPortion", "editPortion"],
  group: ["addGroup", "editGroup"], option: ["addOption", "editOption"],
};

const metrics = [
  ["weight", "weight_grams", "weight_delta_grams", "1"],
  ["kcal", "kcal", "kcal_delta", "1"],
  ["protein", "protein", "protein_delta", "0.1"],
  ["fat", "fat", "fat_delta", "0.1"],
  ["carbs", "carbs", "carbs_delta", "0.1"],
] as const;

export function editButton(label: string, kind: EditKind, id?: number, parent?: number, style = "secondary") {
  return `<button class="${style}" type="button" data-manager="edit" data-kind="${kind}"
    ${id === undefined ? "" : `data-id="${id}"`} ${parent === undefined ? "" : `data-parent="${parent}"`}>
    ${id === undefined ? icon("plus") : ""}${h(label)}</button>`;
}

function field(label: string, name: string, value: unknown, attributes = "") {
  return `<label class="editor-field"><span>${label}</span>
    <input name="${name}" value="${h(value)}" ${attributes}></label>`;
}

function textarea(label: string, name: string, value: unknown) {
  return `<label class="editor-field"><span>${label}</span><textarea name="${name}" rows="3">${h(value)}</textarea></label>`;
}

function checkbox(label: string, name: string, checked: boolean, value = "yes") {
  return `<label class="editor-check"><input type="checkbox" name="${name}" value="${value}" ${checked ? "checked" : ""}>
    <span>${h(label)}</span></label>`;
}

function dishFields(menu: ManagedMenu, dish: ManagedDish | undefined, parent: number | undefined, t: Translator) {
  const category = menu.categories.find((entry) => entry.dishes.some((record) => record.id === dish?.id));
  const groups = new Map(menu.modifier_groups.map((group) => [group.id, group]));
  const linked = dish?.modifier_groups.map((group) => group.id) ?? [];
  const orderedGroupIds = [...new Set([...linked, ...groups.keys()])];
  return `
    <label class="editor-field"><span>${t("category")}</span><select name="category_id" required>
      ${menu.categories.map((entry) => `<option value="${entry.id}" ${entry.id === (category?.id ?? parent) ? "selected" : ""}>
        ${h(entry.name)}</option>`).join("")}</select></label>
    ${textarea(t("description"), "description", dish?.description)}
    ${textarea(t("ingredients"), "ingredients_list", dish?.ingredients_list.join("\n"))}
    ${field(t("photoUrl"), "photo_url", dish?.photo_url, 'inputmode="url"')}
    ${checkbox(t("available"), "is_available", dish?.is_available ?? true)}
    <fieldset class="editor-fieldset"><legend>${t("nutrition")}</legend><div class="editor-grid">
      ${metrics.map(([label, key, , step]) => field(t(label), key, dish?.[key], `type="number" step="${step}" min="0"`)).join("")}
    </div></fieldset>
    ${groups.size ? `<fieldset class="editor-fieldset"><legend>${t("modifierGroups")}</legend>
      ${orderedGroupIds.flatMap((id) => {
        const group = groups.get(id);
        return group ? [checkbox(group.name, "modifier_group_ids", linked.includes(id), String(id))] : [];
      }).join("")}</fieldset>` : ""}`;
}

export function menuEditorView(menu: ManagedMenu, edit: MenuEditor, t: Translator) {
  const dishes = menu.categories.flatMap((category) => category.dishes);
  const dish = dishes.find((entry) => entry.id === (edit.kind === "portion" ? edit.parent : edit.id));
  const group = menu.modifier_groups.find((entry) => entry.id === (edit.kind === "option" ? edit.parent : edit.id));
  const category = menu.categories.find((entry) => entry.id === edit.id);
  const portion = dish?.portions.find((entry) => entry.id === edit.id);
  const option = group?.options.find((entry) => entry.id === edit.id);
  const current = { category, dish, group, portion, option }[edit.kind];
  const title = t(headings[edit.kind][edit.id === undefined ? 0 : 1]);
  const extraFields = {
    category: () => field(t("sortOrder"), "sort_order", category?.sort_order ?? 0, 'type="number" step="1" required'),
    dish: () => dishFields(menu, dish, edit.parent, t),
    portion: () => field(t("multiplier"), "multiplier", portion?.multiplier ?? 1, 'type="number" step="0.01" min="0.01" max="99.99" required')
      + checkbox(t("defaultPortion"), "is_default", portion?.is_default ?? false),
    group: () => checkbox(t("requiredGroup"), "is_required", group?.is_required ?? false)
      + checkbox(t("multipleOptions"), "is_multiple", group?.is_multiple ?? false)
      + checkbox(t("scaleOptions"), "scales_with_portion", group?.scales_with_portion ?? false),
    option: () => `<fieldset class="editor-fieldset"><legend>${t("nutritionDeltas")}</legend><div class="editor-grid">
      ${metrics.map(([label, , key, step]) => field(t(label), key, option?.[key] ?? 0, `type="number" step="${step}" required`)).join("")}
    </div></fieldset>`,
  }[edit.kind]();
  const children = edit.kind === "dish" && dish ? `<section class="panel manage-children">
    <h2>${t("portions")}</h2>${dish.portions.map((entry) => editButton(entry.name, "portion", entry.id, dish.id)).join("")}
    ${editButton(t("addPortion"), "portion", undefined, dish.id)}</section>`
    : edit.kind === "group" && group ? `<section class="panel manage-children">
      <h2>${t("options")}</h2>${group.options.map((entry) => editButton(entry.name, "option", entry.id, group.id)).join("")}
      ${editButton(t("addOption"), "option", undefined, group.id)}</section>` : "";

  return `<h1>${title}</h1>
    <form class="panel editor-form" data-form="menu-editor">
      ${field(t("name"), "name", current?.name, "required")}
      ${extraFields}
      <button class="primary" type="submit">${t("save")}</button>
    </form>${children}`;
}

export function editorCollection(edit: MenuEditor) {
  switch (edit.kind) {
    case "category": return "categories";
    case "dish": return "dishes";
    case "portion": return `dishes/${edit.parent}/portions`;
    case "group": return "modifier_groups";
    case "option": return `modifier_groups/${edit.parent}/options`;
  }
}

export function editorPayload(kind: EditKind, form: FormData) {
  const text = (key: string) => String(form.get(key) ?? "").trim();
  const optionalNumber = (key: string) => text(key) ? Number(text(key)) : null;
  const name = text("name");
  switch (kind) {
    case "category": return { name, sort_order: Number(text("sort_order")) };
    case "dish": return {
      name, category_id: Number(text("category_id")), description: text("description") || null,
      photo_url: text("photo_url") || null, is_available: form.has("is_available"),
      ingredients_list: text("ingredients_list").split(/\r?\n/).map((entry) => entry.trim()).filter(Boolean),
      modifier_group_ids: form.getAll("modifier_group_ids").map(Number),
      ...Object.fromEntries(metrics.map(([, key]) => [key, optionalNumber(key)])),
    };
    case "portion": return { name, multiplier: Number(text("multiplier")), is_default: form.has("is_default") };
    case "group": return { name, is_required: form.has("is_required"), is_multiple: form.has("is_multiple"),
      scales_with_portion: form.has("scales_with_portion") };
    case "option": return { name, ...Object.fromEntries(metrics.map(([, , key]) => [key, Number(text(key))])) };
  }
}
