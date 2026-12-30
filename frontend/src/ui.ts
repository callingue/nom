const icons = {
  home: '<path d="m3 10 9-7 9 7v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><path d="M9 21v-6h6v6"/>',
  orders: '<rect x="5" y="3" width="14" height="18" rx="2"/><path d="M9 8h6m-6 4h6m-6 4h4"/>',
  profile: '<circle cx="12" cy="8" r="4"/><path d="M4 21v-2a7 7 0 0 1 7-5h2a7 7 0 0 1 7 5v2"/>',
  family: '<circle cx="9" cy="8" r="3"/><path d="M3 19v-2a5 5 0 0 1 5-5h2a5 5 0 0 1 5 5v2zm13-14a3 3 0 0 1 0 6m2 2a4 4 0 0 1 3 4v2h-2"/>',
  cart: '<path d="m3 9 2 10h14l2-10zm4 0 3-5m7 5-3-5m-6 8 1 4m7-4-1 4"/>',
  down: '<path d="m6 9 6 6 6-6"/>',
  back: '<path d="M20 12H4m7-7-7 7 7 7"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  minus: '<path d="M5 12h14"/>',
  search: '<circle cx="10.8" cy="10.8" r="6.8"/><path d="m16 16 4 4"/>',
  check: '<path d="m5 12 4 4L19 6"/>',
  calendar: '<rect x="3" y="5" width="18" height="16" rx="2"/><path d="M7 3v4m10-4v4M3 10h18"/>',
  pot: '<path d="M4 11h16v6a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4zm-2 2h2m16 0h2M4 8h16m-11 0V6a3 3 0 0 1 6 0v2"/>',
  leaf: '<path d="M20 4c-9 0-14 3-14 9a5 5 0 0 0 5 5c6 0 9-5 9-14ZM4 20l10-9"/>',
  edit: '<path d="M12 20h9M4 20l1-5L16 4l4 4L9 19zm10-14 4 4"/>',
};

export type Icon = keyof typeof icons;
export function icon(name: Icon) {
  return `<svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.85" stroke-linecap="round" stroke-linejoin="round">${icons[name]}</svg>`;
}

export function escapeHtml(value: unknown): string {
  return String(value ?? "").replace(/[&<>"']/g, (character) => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
  })[character]!);
}

export function safePhoto(url: string | null | undefined): string | null {
  if (!url) return null;
  try {
    const parsed = new URL(url, window.location.origin);
    return ["https:", "http:"].includes(parsed.protocol) ? escapeHtml(parsed.href) : null;
  } catch {
    return null;
  }
}

export function readStorage(key: string) {
  try { return window.localStorage.getItem(key); } catch { return null; }
}

export function writeStorage(key: string, value: string) {
  try { window.localStorage.setItem(key, value); } catch { /* Storage can be disabled by the host. */ }
}
