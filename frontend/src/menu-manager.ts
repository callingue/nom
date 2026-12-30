import { Api, ApiError } from "./api.js";
import type { TranslationKey, Translator } from "./i18n.js";
import { editButton, editorCollection, editorPayload, menuEditorView } from "./menu-editor.js";
import type { EditKind, MenuEditor } from "./menu-editor.js";
import type { ManagedMenu } from "./types.js";
import { escapeHtml as h } from "./ui.js";

type ManagerTab = "catalog" | "groups";

export class MenuManager {
  private familyId: number | undefined;
  private menu: ManagedMenu | undefined;
  private editor: MenuEditor | undefined;
  private tab: ManagerTab = "catalog";
  private loading = false;
  private saving = false;
  private notice: TranslationKey | undefined;
  private request = 0;

  constructor(private readonly api: Api, private readonly refresh: () => void, private readonly onChange: () => void) {}

  reset() {
    this.request++;
    this.familyId = undefined;
    this.menu = undefined;
    this.editor = undefined;
    this.notice = undefined;
    this.tab = "catalog";
    this.loading = false;
    this.saving = false;
  }

  open(familyId: number) {
    this.reset();
    this.familyId = familyId;
    void this.load();
  }

  private async load() {
    if (!this.familyId) return;
    const request = ++this.request;
    this.loading = true;
    this.refresh();
    try {
      const menu = await this.api.managedMenu(this.familyId);
      if (request === this.request) this.menu = menu;
    } catch (error) {
      if (request === this.request) {
        this.menu = undefined;
        this.notice = this.errorMessage(error);
      }
    } finally {
      if (request === this.request) {
        this.loading = false;
        this.refresh();
      }
    }
  }

  back() {
    if (this.saving) return true;
    if (!this.editor) return false;
    this.notice = undefined;
    this.editor = this.parentEditor(this.editor);
    this.refresh();
    window.scrollTo(0, 0);
    return true;
  }

  private parentEditor(editor: MenuEditor): MenuEditor | undefined {
    if (editor.kind === "portion") return { kind: "dish", id: editor.parent };
    if (editor.kind === "option") return { kind: "group", id: editor.parent };
  }

  view(t: Translator) {
    const notice = this.notice ? `<p class="notice" role="status">${t(this.notice)}</p>` : "";
    if (this.loading && !this.menu) return `<p class="empty-state" role="status">${t("loadingMenu")}</p>`;
    if (!this.menu) return `<section class="page-stack"><h1>${t("manageMenu")}</h1>
      ${notice}<button class="secondary" data-manager="reload">${t("retry")}</button></section>`;
    if (this.editor) return `<section class="page-stack manage">${notice}${menuEditorView(this.menu, this.editor, t)}</section>`;

    return `<section class="page-stack manage"><h1>${t("manageMenu")}</h1>${notice}
      <div class="manage-tabs language">
        <button data-manager="catalog" aria-pressed="${this.tab === "catalog"}">${t("categories")}</button>
        <button data-manager="groups" aria-pressed="${this.tab === "groups"}">${t("modifierGroups")}</button>
      </div>
      ${this.tab === "catalog" ? this.catalogView(this.menu, t) : this.groupsView(this.menu, t)}
    </section>`;
  }

  private catalogView(menu: ManagedMenu, t: Translator) {
    return `${editButton(t("addCategory"), "category", undefined, undefined, "primary")}
      ${menu.categories.length ? menu.categories.map((category) => `<section class="panel manage-category">
        <div class="manage-heading"><h2>${h(category.name)}</h2>
        ${editButton(t("editCategory"), "category", category.id)}</div>
        ${category.dishes.map((dish) => `<div class="manage-dish">
          <div class="manage-dish__label"><strong>${h(dish.name)}</strong>
            <span class="availability${dish.is_available ? "" : " availability--hidden"}">${t(dish.is_available ? "available" : "hidden")}</span></div>
          <div class="manage-dish__actions">
            ${editButton(t("editDish"), "dish", dish.id, category.id)}
            <button type="button" class="secondary" data-manager="visibility" data-id="${dish.id}" data-visible="${!dish.is_available}">
              ${t(dish.is_available ? "hideDish" : "showDish")}</button></div>
        </div>`).join("")}
        ${editButton(t("addDish"), "dish", undefined, category.id)}</section>`).join("")
      : `<p class="empty-state">${t("noCategories")}</p>`}`;
  }

  private groupsView(menu: ManagedMenu, t: Translator) {
    return `${editButton(t("addGroup"), "group", undefined, undefined, "primary")}
      ${menu.modifier_groups.length ? menu.modifier_groups.map((group) => `<section class="panel manage-heading">
        <div><h2>${h(group.name)}</h2><p>${t("options")} · ${group.options.length}</p></div>
        ${editButton(t("editGroup"), "group", group.id)}</section>`).join("")
      : `<p class="empty-state">${t("noModifierGroups")}</p>`}`;
  }

  async click(button: HTMLButtonElement) {
    if (this.saving || this.loading) return;
    this.notice = undefined;
    switch (button.dataset.manager) {
      case "reload": await this.load(); break;
      case "catalog":
      case "groups":
        this.tab = button.dataset.manager;
        this.refresh();
        break;
      case "edit":
        this.editor = {
          kind: button.dataset.kind as EditKind,
          id: button.dataset.id ? Number(button.dataset.id) : undefined,
          parent: button.dataset.parent ? Number(button.dataset.parent) : undefined,
        };
        this.refresh();
        window.scrollTo(0, 0);
        break;
      case "visibility":
        await this.changeVisibility(button);
        break;
    }
  }

  private async changeVisibility(button: HTMLButtonElement) {
    if (!this.familyId) return;
    const familyId = this.familyId;
    this.saving = true;
    button.disabled = true;
    try {
      await this.api.writeMenu(familyId, "dishes", Number(button.dataset.id), { is_available: button.dataset.visible === "true" });
      if (familyId === this.familyId) await this.saved();
    } catch (error) {
      if (familyId === this.familyId) this.notice = this.errorMessage(error);
    } finally {
      button.disabled = false;
      if (familyId === this.familyId) {
        this.saving = false;
        this.refresh();
      }
    }
  }

  async submit(form: HTMLFormElement, t: Translator) {
    if (!this.editor || !this.familyId || this.saving || this.loading) return;
    const edit = this.editor;
    const familyId = this.familyId;
    const fields = editorPayload(edit.kind, new FormData(form));
    const submit = form.querySelector<HTMLButtonElement>('[type="submit"]')!;
    const message = form.querySelector(".editor-error");
    message?.remove();
    form.querySelector('[aria-invalid="true"]')?.removeAttribute("aria-invalid");
    this.saving = true;
    submit.disabled = true;
    submit.textContent = t("saving");
    try {
      const { id } = await this.api.writeMenu(familyId, editorCollection(edit), edit.id, fields);
      if (familyId !== this.familyId) return;
      this.editor = this.parentEditor(edit) ??
        (edit.kind === "dish" || edit.kind === "group" ? { ...edit, id } : undefined);
      await this.saved();
    } catch (error) {
      if (!form.isConnected) return;
      const feedback = document.createElement("p");
      feedback.className = "editor-error notice";
      feedback.role = "alert";
      feedback.textContent = t(this.errorMessage(error));
      form.prepend(feedback);
      if (error instanceof ApiError && error.field) {
        const field = form.elements.namedItem(error.field);
        if (field instanceof HTMLElement) {
          field.setAttribute("aria-invalid", "true");
          field.focus();
        }
      }
    } finally {
      if (familyId === this.familyId) this.saving = false;
      submit.disabled = false;
      submit.textContent = t("save");
    }
  }

  private async saved() {
    this.notice = "saved";
    this.onChange();
    await this.load();
  }

  private errorMessage(error: unknown): TranslationKey {
    if (error instanceof ApiError) {
      if (error.status === 401) return "expired";
      if (error.status === 403 || error.status === 404) return "manageForbidden";
      if (error.status === 422) return "invalidMenuFields";
    }
    return "networkError";
  }
}
