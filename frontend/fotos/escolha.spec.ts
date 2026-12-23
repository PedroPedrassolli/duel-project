import { mkdirSync, writeFileSync } from "node:fs";
import { test, type Page } from "@playwright/test";
import { mockSession } from "../e2e/support.ts";
import { layoutProblems } from "../e2e/layoutCheck.ts";
import { DECK, mockApi } from "../e2e/layoutMocks.ts";
import { ERA_CARDS, ERA_DATA, RECIPES } from "../e2e/eraMocks.ts";

const FOTO = process.env.FOTO ?? "depois";
const before = FOTO === "antes";
const SIZES = [
  [320, 640],
  [360, 739],
  [768, 1024],
  [1280, 800],
  [1920, 1080],
] as const;
mkdirSync("fotos/out", { recursive: true });

async function shot(page: Page, name: string, width: number, fullPage = false) {
  await page.evaluate(() => document.fonts.ready);
  await page.waitForTimeout(500);
  const found = await layoutProblems(page).catch((error: Error) => [String(error)]);
  await page.screenshot({ path: `fotos/out/${FOTO}-${name}-${width}.jpg`, quality: 80, fullPage });
  writeFileSync(`fotos/out/${FOTO}-${name}-${width}.json`, JSON.stringify(found));
}

const covers = [89943723, 89631139, 44508094, 16178681, 46986414];
const deck = (id: number, name: string, main: number, extra: number, era: string) => ({
  ...DECK,
  id,
  name,
  counts: { main, extra },
  valid: true,
  era,
  cover: [covers[id - 7]],
  last_used_at: id === 9 ? "2026-12-23T12:00:00Z" : null,
});
const DECKS = [
  deck(7, "Heróis Elementais", 40, 15, "gx"),
  deck(8, "Dragões do Kaiba", 41, 6, "gx"),
  deck(9, "Sincro da Yusei", 40, 15, "5ds"),
  deck(10, "Teste de Pêndulo com um nome bem comprid", 40, 15, "arcv"),
  deck(11, "Rascunho", 12, 0, "gx"),
];
const names = ["Trudge", "Leo", "Luna", "Akiza", "Crow", "Jack", "Yusei"];
const decks = ["Goyo", "Morphtron", "Fadas Antigas", "Plantas", "Blackwing", "Ressonadores", "Sucata"];
const beaten = names.map((name, index) => ({
  ...RECIPES["/api/characters"].characters[1],
  id: name.toLowerCase(),
  position: index + 1,
  name,
  deck: decks[index],
  signature: { ...ERA_CARDS[index % 4], image: ERA_CARDS[index % 4]?.code },
}));
const rest = RECIPES["/api/characters"].characters;
const characters = [...rest.slice(0, 1), ...beaten, ...rest.slice(4)];
const stock = beaten.map((each, index) => ({ id: each.id, cards: 40, owned: 40 - index * 8 + (index > 5 ? 8 : 0) }));
const recipe = (index: number) => ({
  ...stock[index],
  missing: ERA_CARDS.map((card) => ({
    card_id: card.id,
    quantity: index * 2,
    packs: [{ id: 1, name: "Casa Mal-Assombrada" }],
  })),
});
const ROOM = ERA_DATA["/api/rooms/ABC234"] as { players: object[] };
const DATA = {
  ...ERA_DATA,
  "/api/decks": DECKS,
  "/api/rooms/ABC234": { ...ROOM, max_era: "5ds" },
  "/api/characters": { characters },
  "/api/characters/recipes": stock,
  ...Object.fromEntries(
    stock.map((each, index) => [`/api/characters/${each.id}/recipe`, recipe(index)]),
  ),
};

for (const [width, height] of SIZES) {
  test(`sala ${width}`, async ({ page }) => {
    await mockSession(page, { loggedIn: true, new_eras: true });
    await mockApi(page, 0, DATA);
    await page.setViewportSize({ width, height });
    await page.goto("/salas/ABC234");
    if (before) await page.getByRole("radio", { name: /^Sincro/ }).check();
    else await page.getByRole("button", { name: "Trocar de deck" }).waitFor();
    await shot(page, "sala", width, true);
    if (before) return;
    await page.getByRole("button", { name: "Trocar de deck" }).click();
    await page.getByRole("button", { name: /^DM e GX/ }).click();
    await shot(page, "sala-janela", width);
    await page.getByRole("button", { name: /^Arc-V/ }).click();
    await shot(page, "sala-limite", width);
    await page.getByRole("button", { name: /^ZEXAL/ }).click();
    await shot(page, "sala-vazia", width);
    await page.route("**/api/rooms/ABC234", (route) =>
      route.fulfill({
        json: {
          data: { ...ROOM, players: [{ ...ROOM.players[0], ready: true, deck_chosen: true, deck_id: 7 }] },
        },
      }),
    );
    await page.goto("/salas/ABC234");
    await page.getByRole("button", { name: "Não estou pronto" }).waitFor();
    await shot(page, "sala-pronto", width, true);
  });

  test(`robos ${width}`, async ({ page }) => {
    await mockSession(page, { loggedIn: true, new_eras: true });
    await mockApi(page, 0, {
      ...DATA,
      "/api/characters": { characters: characters.map((each) => ({ ...each, status: "beaten" })) },
    });
    await page.setViewportSize({ width, height });
    await page.goto("/personagens?epoca=5ds&duelar=yusei");
    await page.getByRole("dialog").waitFor();
    await shot(page, "robos", width);
  });

  test(`copiar ${width}`, async ({ page }) => {
    await mockSession(page, { loggedIn: true, new_eras: true });
    await mockApi(page, 0, DATA);
    await page.setViewportSize({ width, height });
    await page.goto("/decks");
    await page.getByRole("button", { name: "Copiar deck de personagem" }).click();
    await page.getByRole("radio", { name: /^Leo/ }).check();
    await shot(page, "copiar", width);
  });
}
