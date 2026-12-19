import { expect, test, type Page } from "@playwright/test";
import { expectAccessible, mockSession, apiError, mockCatalog } from "../e2e/support.ts";

const cards = [
  { id: 1, name: "Dark Magician", name_pt: "Mago Negro", card_type: "Monster", image: 46986414 },
  { id: 2, name: "Pot of Greed", name_pt: "Pote da Ganância", card_type: "Spell", image: 55144522 },
  { id: 3, name: "Clear World", name_pt: "Mundo Claro", card_type: "Spell", image: 511000306 },
];
const PIXEL = Buffer.from(
  "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=",
  "base64",
);
const shop = {
  balance: 120,
  level: 3,
  packs: [
    {
      id: 10,
      name: "Beginner Monsters",
      price: 50,
      cards_per_pack: 5,
      available: true,
      hint: null,
      new: true,
      card_count: 3,
      missing: 1,
      ultra_left: 7,
    },
    {
      id: 11,
      name: "Making the Team 1",
      price: 100,
      cards_per_pack: 5,
      available: false,
      hint: "Chegue ao nível 27.",
      progress: 11,
      new: false,
      card_count: 3,
      missing: 3,
      ultra_left: null,
    },
  ],
};
const packs = [
  {
    id: 10,
    name: "Beginner Monsters",
    position: 1,
    card_count: 3,
    cover: 1,
    cover_image: 46986414,
    card_ids: [1, 2],
  },
  {
    id: 11,
    name: "Making the Team 1",
    position: 2,
    card_count: 3,
    cover: 2,
    cover_image: 55144522,
    card_ids: [3],
  },
];
const drawn = (id: number, rarity: string, isNew: boolean) => ({ id, rarity, new: isNew });
const opening = [
  drawn(1, "ultra_rare", true),
  drawn(2, "common", true),
  drawn(2, "common", false),
  drawn(3, "common", false),
  { ...drawn(1, "ultra_rare", false), rare_slot: true },
];

async function mockShop(page: Page, images: string[] = [], failFirst = false) {
  await page.route(/\.pages\.dev\//, (route) => {
    const url = new URL(route.request().url());
    images.push(url.pathname);
    if (failFirst && !url.search.includes("tentativa")) return route.abort();
    return route.fallback();
  });
  await mockSession(page, { loggedIn: true });
  await mockCatalog(page, { cards, packs });
  await page.route("**/api/shop", (route) => route.fulfill({ json: { data: shop } }));
  await page.route("**/api/shop/seen", (route) => route.fulfill({ status: 204 }));
  const sent: unknown[] = [];
  await page.route("**/api/shop/purchases", (route) => {
    const body = route.request().postDataJSON() as { count: number };
    sent.push(body);
    const openings = Array.from({ length: body.count }, () => opening);
    return route.fulfill({ status: 201, json: { data: { balance: 70, openings } } });
  });
  return sent;
}

const WIDTHS_FOTO: [string, number, number][] = [
  ["celular", 390, 844],
  ["computador", 1440, 900],
];
async function foto(page: Page, name: string, full = true) {
  await page.waitForLoadState("networkidle");
  await page.waitForTimeout(600);
  await page.screenshot({ path: `fotos/out/${name}.png`, fullPage: full });
}

test("foto da abertura de pacote", async ({ page }) => {
  await mockShop(page);
  for (const [device, width, height] of WIDTHS_FOTO) {
    await page.setViewportSize({ width, height });
    await page.goto("/loja");
    await foto(page, `Loja-real-${device}`);
    await page.getByRole("button", { name: "Comprar 1", exact: true }).click();
    const dialog = page.getByRole("dialog");
    await foto(page, `Pacote-fechado-${device}`, false);
    await dialog.getByRole("button", { name: "Virar todas" }).click();
    await page.waitForTimeout(800);
    await foto(page, `Pacote-aberto-${device}`, false);
    await dialog.getByRole("button", { name: "Fechar o pacote" }).click();
  }
});
