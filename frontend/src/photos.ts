import type { Dish } from "./types.js";
import { icon, safePhoto } from "./ui.js";

type Crop = [left: number, top: number, width: number, height: number];
const foodCrops: Array<[RegExp, Crop]> = [
  [/сырник|syrniki/i, [21, 393, 194, 135]],
  [/овсян|каша|oatmeal|porridge/i, [231, 393, 192, 135]],
  [/боул|куриц|chicken|bowl/i, [21, 608, 194, 135]],
  [/блин|олад|pancake/i, [231, 608, 192, 135]],
];

export function cropStyle([left, top, width, height]: Crop) {
  return `--crop-size:${1752 / width * 100}% ${898 / height * 100}%;--crop-position:${left / (1752 - width) * 100}% ${top / (898 - height) * 100}%`;
}

export function dishPhoto(dish: Pick<Dish, "name" | "photo_url">, wide = false) {
  const photo = safePhoto(dish.photo_url);
  const crop = foodCrops.find(([name]) => name.test(dish.name))?.[1];
  const artwork = wide && crop === foodCrops[0][1] ? [454, 76, 408, 241] as Crop : crop;
  const fallback = artwork
    ? `<span class="photo__fallback reference-crop" style="${cropStyle(artwork)}"></span>`
    : `<span class="photo__fallback photo__placeholder">${icon("pot")}</span>`;
  return `<div class="photo${wide ? " photo--wide" : ""}">${fallback}
    ${photo ? `<img src="${photo}" alt="" loading="${wide ? "eager" : "lazy"}" decoding="async" referrerpolicy="no-referrer">` : ""}
  </div>`;
}
