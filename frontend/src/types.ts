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

export interface ManagedDish extends Dish { is_available: boolean; }
export interface ManagedCategory extends Omit<Category, "dishes"> {
  sort_order: number;
  dishes: ManagedDish[];
}
export interface ManagedMenu extends Omit<Menu, "categories"> {
  categories: ManagedCategory[];
  modifier_groups: ModifierGroup[];
}

export type OrderStatus = "pending" | "cooking" | "ready" | "cancelled";

export interface OrderItemInput {
  dish_id: number;
  portion_id: number | null;
  modifier_option_ids: number[];
  quantity: number;
}

export interface OrderInput {
  items: OrderItemInput[];
  scheduled_for: string | null;
  comment: string | null;
}

export interface OrderItem {
  id: number;
  dish_id: number | null;
  quantity: number;
  dish_name_snapshot: string;
  portion_name_snapshot: string | null;
  modifiers_snapshot: string[];
  nutrition_snapshot: Partial<import("./nutrition.js").Nutrition>;
}

export interface Order {
  id: number;
  family_id: number;
  customer_id: number;
  chef_id: number | null;
  status: OrderStatus;
  comment: string | null;
  scheduled_for: string | null;
  created_at: string;
  items: OrderItem[];
}

export interface TelegramApp {
  initData: string;
  initDataUnsafe?: { start_param?: string; user?: { language_code?: string } };
  ready(): void;
  expand(): void;
  isVersionAtLeast?(version: string): boolean;
  setHeaderColor?(color: string): void;
  setBackgroundColor?(color: string): void;
  BackButton?: { show(): void; hide(): void; onClick(callback: () => void): void };
}

declare global {
  interface Window { Telegram?: { WebApp?: TelegramApp }; }
}
