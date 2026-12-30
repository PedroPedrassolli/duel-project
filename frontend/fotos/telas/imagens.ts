import { existsSync, readFileSync } from "node:fs";
import type { Page } from "@playwright/test";

const ORIGINALS = process.env.CARTAS ?? "/tmp/cartas";
const REAL = process.env.IMAGENS === "de verdade";
const DATA = new URL("./dados/", import.meta.url);
type Card = {
  image?: number;
  name: string;
  name_pt?: string;
  monster_types?: string[];
  card_type?: string;
  arrows?: number;
  era?: string;
};
const FRAMES: [string, string][] = [
  ["Link", "#1f6fb5"],
  ["Pendulum", "#3d9c7a"],
  ["Fusion", "#8a4ea8"],
  ["Synchro", "#d9d9e2"],
  ["Xyz", "#26242e"],
  ["Ritual", "#4d6fc9"],
  ["Token", "#9a9a9a"],
  ["Normal", "#d8b25a"],
];
const SPOTS: [number, number, number][] = [
  [0x40, 14, 62],
  [0x80, 100, 52],
  [0x100, 186, 62],
  [0x8, 12, 140],
  [0x20, 188, 140],
  [0x1, 14, 214],
  [0x2, 100, 222],
  [0x4, 186, 214],
];
let byImage: Map<number, Card> | undefined;

function cards() {
  byImage ??= new Map(
    (JSON.parse(readFileSync(new URL("cards.json", DATA), "utf8")).data as Card[]).map((card) => [
      card.image ?? 0,
      card,
    ]),
  );
  return byImage;
}

const escape = (text: string) => text.replace(/[&<>"]/g, (char) => `&#${char.charCodeAt(0)};`);

function drawing(image: number) {
  const card = cards().get(image);
  const types = card?.monster_types ?? [];
  const color =
    FRAMES.find(([type]) => types.includes(type))?.[1] ??
    (card?.card_type === "Spell" ? "#1d9a84" : card?.card_type === "Trap" ? "#b0407c" : "#b9683a");
  const hue = (image * 47) % 360;
  const arrows = SPOTS.map(([bit, x, y]) =>
    card?.arrows
      ? `<circle cx="${x}" cy="${y}" r="7" fill="${card.arrows & bit ? "#e23b2e" : "#555"}"/>`
      : "",
  ).join("");
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 292" width="400" height="584"><defs><linearGradient id="g" x2="1" y2="1"><stop stop-color="hsl(${hue} 60% 55%)"/><stop offset="1" stop-color="hsl(${(hue + 70) % 360} 60% 22%)"/></linearGradient></defs><rect width="200" height="292" rx="6" fill="${color}"/><text x="14" y="28" font-family="serif" font-size="14" fill="#fff" stroke="#000" stroke-width=".3">${escape((card?.name ?? String(image)).slice(0, 24))}</text><rect x="22" y="58" width="156" height="158" fill="url(#g)"/><circle cx="100" cy="${110 + (image % 40)}" r="${26 + (image % 20)}" fill="hsl(${(hue + 180) % 360} 70% 70% / .75)"/><rect x="14" y="226" width="172" height="54" fill="#f3ead2"/>${arrows}</svg>`;
}

const SITE = 1_000_000_000;
export const missing = new Set<number>();

export async function cardImages(page: Page) {
  await page.context().route(/\.pages\.dev\//, (route) => {
    const image = Number(/(\d+)\.webp/.exec(route.request().url())?.[1]);
    const code = image % SITE;
    const vrains = image >= 2 * SITE || cards().get(image)?.era === "vrains";
    const file = `${ORIGINALS}/${code}.jpg`;
    if (existsSync(file)) return route.fulfill({ path: file });
    if (REAL && !vrains) return route.continue();
    if (vrains) missing.add(code);
    return route.fulfill({ contentType: "image/svg+xml", body: drawing(image) });
  });
}
