import { existsSync, mkdirSync, readFileSync } from "node:fs";
import { test, type Page } from "@playwright/test";
import { PLAYER, mockSession } from "../e2e/support.ts";
import { MATCH, SHOP, mockApi } from "../e2e/layoutMocks.ts";
import { layoutProblems } from "../e2e/layoutCheck.ts";
import { ERA_DATA } from "../e2e/eraMocks.ts";
import { CARDS, LINK_MATCH, SEM_LINK } from "./mesa.ts";

type Pack = { name: string; cover: number; price: number; hint: string | null; count: number };
const read = (name: string) => readFileSync(new URL(name, import.meta.url), "utf8");
const data = JSON.parse(read("./vrains.json"));
const OUT = process.env.OUT ?? "/tmp/fotos";
const ORIGINALS = process.env.CARTAS ?? "/tmp/cartas";
Object.assign(PLAYER, { email_verified: true, nickname: "Pedrassolli", dp: 4210, level: 12 });
mkdirSync(OUT, { recursive: true });

const packs = (data.packs as Pack[]).map((pack, index) => ({
  id: index + 1,
  name: pack.name,
  era: "vrains",
  position: index + 1,
  card_count: pack.count,
  cover: 1,
  cover_image: 2_000_000_000 + pack.cover,
}));
const shop = {
  ...SHOP,
  balance: 4210,
  level: 12,
  packs: (data.packs as Pack[]).map((pack, index) => ({
    ...SHOP.packs[0],
    id: index + 1,
    name: pack.name,
    era: "vrains",
    price: pack.price,
    available: pack.hint === null,
    hint: pack.hint,
    progress: Number(/tem (\d+)%/.exec(pack.hint ?? "")?.[1] ?? Number.NaN) || null,
    new: index === 0,
    card_count: pack.count,
    missing: pack.count - 9,
    ultra_left: pack.hint === null ? 6 : null,
  })),
};
const TEXT = {
  text: data.text.name,
  text_pt: data.text.name,
  packs: [{ id: 21, rarity: "ultra_rare" }],
};
const details = (cards: { id: number }[]) => ({
  "/api/cards": cards,
  "/api/cards/details": Object.fromEntries(cards.map((card) => [card.id, TEXT])),
  ...Object.fromEntries(cards.map((card) => [`/api/cards/${card.id}`, { ...card, ...TEXT }])),
});
const starters = ERA_DATA["/api/characters"].starters;
const site = {
  ...ERA_DATA,
  ...details(data.cards),
  "/api/packs": packs,
  "/api/shop": shop,
  "/api/characters": { characters: data.characters, starters },
};
const place = {
  ...LINK_MATCH,
  view: {
    ...LINK_MATCH.view,
    sides: LINK_MATCH.view.sides.map((side, index) =>
      index
        ? side
        : { ...side, monsters: side.monsters.map((card, zone) => (zone === 5 ? null : card)) },
    ),
    prompt: { type: "select_place", player: 0, count: 1, flag: 0xffffffff & ~0x2a },
  },
};
const duel = (match: object) => ({ ...details(CARDS as never), "/api/matches/5": match });
const link = (page: Page) => page.getByRole("button", { name: /^Falante|^Decod|Link 3/ }).first().click();
const names = { ...MATCH, players: [{ ...MATCH.players[0], nickname: "Pedrassolli" }, { ...MATCH.players[1], nickname: "Playmaker" }] };
const named = (match: object) => ({ ...match, players: names.players });

const SCREENS: [string, string, object, ((page: Page) => Promise<unknown>) | null, [number, number][]][] = [
  ["mesa-hoje", "/duelo/5", duel(named(SEM_LINK)), null, [[390, 844], [1280, 800]]],
  ["mesa-link", "/duelo/5", duel(named(LINK_MATCH)), null, [[320, 568], [390, 844], [768, 1024], [1280, 800], [844, 390]]],
  ["mesa-zona", "/duelo/5", duel(named(place)), (page) => page.getByRole("button", { name: "Ver a mesa" }).click(), [[390, 844], [1280, 800]]],
  ["mesa-carta", "/duelo/5", duel(named(LINK_MATCH)), link, [[390, 844], [1280, 800]]],
  ["loja", "/loja?epoca=vrains", site, null, [[390, 844], [1280, 800]]],
  ["personagens", "/personagens?epoca=vrains", site, null, [[390, 844], [1280, 800]]],
  ["cartas", "/cartas?carta=12", site, null, [[1280, 800]]],
  ["cartas", "/cartas", site, null, [[390, 844]]],
  ["filtros", "/cartas", site, async (page) => {
      await page.getByRole("button", { name: "Filtros", exact: true }).click();
      await page.getByRole("button", { name: "Cima", exact: true }).click();
      await page.getByRole("button", { name: "Baixo, esquerda" }).click();
    }, [[390, 844], [1280, 800]]],
];

for (const [name, path, overrides, open, sizes] of SCREENS)
  for (const [width, height] of sizes)
    test(`${name} ${width}`, async ({ page }) => {
      await page.setViewportSize({ width, height });
      await page.emulateMedia({ reducedMotion: "reduce" });
      await mockSession(page, { loggedIn: true });
      await page.context().unroute(/\.pages\.dev\//);
      await page.context().route(/\.pages\.dev\//, (route) => {
        const code = Number(/(\d+)\.webp/.exec(route.request().url())?.[1]) % 1_000_000_000;
        const file = `${ORIGINALS}/${code}.jpg`;
        return existsSync(file) ? route.fulfill({ path: file }) : route.abort();
      });
      await mockApi(page, 0, overrides as Record<string, unknown>);
      await page.goto(path);
      await page.waitForLoadState("networkidle");
      if (open) await open(page);
      await page.waitForTimeout(900);
      console.log(`${name} ${width} ${JSON.stringify(await layoutProblems(page))}`);
      await page.screenshot({ path: `${OUT}/${name}-${width}.jpg`, quality: 82, type: "jpeg", ...(["loja", "personagens"].includes(name) && { fullPage: true, clip: { x: 0, y: 0, width, height: width < 600 ? 1900 : 1500 } }) });
    });
