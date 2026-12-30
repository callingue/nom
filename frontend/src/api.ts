import type { Family, ManagedMenu, Menu, Order, OrderInput, User } from "./types.js";

export class ApiError extends Error {
  constructor(readonly status: number, readonly code?: string, readonly itemIndex?: number, readonly field?: string) {
    super(code ?? `HTTP ${status}`);
  }
}

export class Api {
  constructor(private readonly initData: string) {}

  private async request<T>(path: string, method = "GET", data?: object): Promise<T> {
    const controller = new AbortController();
    const timeout = window.setTimeout(() => controller.abort(), 12_000);
    try {
      const response = await fetch(`/api${path}`, {
        method,
        signal: controller.signal,
        headers: {
          Accept: "application/json",
          Authorization: `tma ${this.initData}`,
          ...(data && { "Content-Type": "application/json" }),
        },
        body: data && JSON.stringify(data),
      });
      if (!response.ok) {
        const body = await response.json().catch(() => undefined);
        throw new ApiError(response.status, body?.error?.code, body?.error?.item_index, body?.error?.field);
      }
      return await response.json() as T;
    } finally {
      window.clearTimeout(timeout);
    }
  }

  login() { return this.request<User>("/telegram/login", "POST"); }
  families() { return this.request<{ families: Family[] }>("/families"); }
  createFamily(name: string) { return this.request<{ family: Family }>("/families", "POST", { name }); }
  joinFamily(code: string) { return this.request<{ family: Family }>("/families/join", "POST", { invite_code: code }); }
  menu(familyId: number) { return this.request<Menu>(`/families/${familyId}/menu`); }
  managedMenu(familyId: number) { return this.request<ManagedMenu>(`/families/${familyId}/menu/manage`); }
  writeMenu(familyId: number, collection: string, id: number | undefined, fields: object) {
    const resource = id === undefined ? collection : `${collection}/${id}`;
    return this.request<{ id: number }>(`/families/${familyId}/menu/manage/${resource}`, id === undefined ? "POST" : "PATCH", fields);
  }
  placeOrder(familyId: number, order: OrderInput) {
    return this.request<{ order: Order }>(`/families/${familyId}/orders`, "POST", order);
  }
  orders(familyId: number) {
    return this.request<{ orders: Order[] }>(`/families/${familyId}/orders`);
  }
  changeOrderStatus(familyId: number, orderId: number, status: "cooking" | "ready") {
    return this.request<{ order: Order }>(`/families/${familyId}/orders/${orderId}/status`, "PATCH", { status });
  }
}
