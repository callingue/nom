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

export type Decimal = number | string;

export interface Portion {
  id: number;
  name: string;
  multiplier: Decimal;
  is_default: boolean;
}

export interface ModifierOption {
  id: number;
  name: string;
  weight_delta_grams: number;
  kcal_delta: number;
  protein_delta: Decimal;
  fat_delta: Decimal;
  carbs_delta: Decimal;
}

export interface ModifierGroup {
  id: number;
  name: string;
  is_required: boolean;
  is_multiple: boolean;
  scales_with_portion: boolean;
  options: ModifierOption[];
}

export interface Dish {
  id: number;
  name: string;
  description: string | null;
  photo_url: string | null;
  ingredients_list: string[];
  weight_grams: number | null;
  kcal: number | null;
  protein: Decimal | null;
  fat: Decimal | null;
  carbs: Decimal | null;
  portions: Portion[];
  modifier_groups: ModifierGroup[];
}

export interface Category {
  id: number;
  name: string;
  dishes: Dish[];
}

export interface Menu {
  family: Pick<Family, "id" | "name">;
  categories: Category[];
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
