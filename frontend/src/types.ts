export type Language = "ru" | "en";
export type Role = "member" | "chef" | "admin";

export interface User {
  id: number;
  telegram_id: number;
  first_name: string;
  username: string | null;
  avatar_url: string | null;
}

export interface Family {
  id: number;
  name: string;
  role: Role;
  invite_code?: string;
  invite_url?: string | null;
}

export interface TelegramApp {
  initData: string;
  initDataUnsafe?: { start_param?: string; user?: { language_code?: string } };
  ready(): void;
  expand(): void;
  setHeaderColor?(color: string): void;
  setBackgroundColor?(color: string): void;
  BackButton?: { show(): void; hide(): void; onClick(callback: () => void): void };
}

declare global {
  interface Window { Telegram?: { WebApp?: TelegramApp }; }
}
