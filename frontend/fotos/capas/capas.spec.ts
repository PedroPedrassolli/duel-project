import { readFileSync } from "node:fs";
import { test, type Page } from "@playwright/test";
import { mockSession } from "../../e2e/support.ts";
import { mockApi, PROFILE, SHOP } from "../../e2e/layoutMocks.ts";
import { ALL_ERAS, VRAINS_DATA, VRAINS_PAGES, VRAINS_STATES } from "../../e2e/vrainsMocks.ts";

type Row = Record<string, unknown> & { code: number };
const read = (name: string) => JSON.parse(readFileSync(new URL(name, import.meta.url), "utf8"));
const real = read("./dados.json") as {
  packs: { name: string; cards: number; price: number; hint: string | null; cover: number }[];
  rivals: { id: string; name: string; group: string; description: string; code: number; pt: string; deck: string; level: number }[];
  groups: { id: string; nome: string; curto: string }[];
};
const links = (read("./links.json") as Row[]).map((card, index) => ({
  ...card,
  id: index === 0 ? 21 : index === 1 ? 22 : 100 + index,
  image: card.code,
  card_type: "Monster",
  era: "vrains",
  rarity: "ultra_rara",
}));
const old = VRAINS_DATA["/api/cards"].filter((card) => card.era !== "vrains").map((card) => ({
  ...card,
  image: (card.code ?? 0) + (["5ds", "zexal", "arcv"].includes(card.era ?? "") && card.code !== 44508094 ? 1_000_000_000 : 0),
}));
const cards = [...old, ...links];
const texts = Object.fromEntries(
  links.map((card) => [card.id, { text: card["text"], text_pt: card["text_pt"], packs: [], source: "" }]),
);

const packs = real.packs.map((pack, index) => ({
  id: 300 + index,
  position: 178 + index,
  name: pack.name,
  era: "vrains",
  price: pack.price,
  cards_per_pack: 5,
  card_count: pack.cards,
  cover_image: pack.cover,
  card_ids: [21],
  hint: pack.hint,
  available: true,
  new: false,
}));
const rivals = real.rivals.map((rival, index) => {
  const group = real.groups.find(({ id }) => id === rival.group);
  return {
    id: rival.id,
    position: index + 1,
    name: rival.name,
    era: "vrains",
    description: rival.description,
    group: { id: rival.group, name: group?.nome, short: group?.curto },
    deck: rival.deck,
    level: rival.level,
    bonus: 1150 + index * 115,
    era_bonus: 50,
    signature: { id: 900 + index, code: rival.code, image: rival.code, name: rival.pt, name_pt: rival.pt },
    wins: 1,
    status: "beaten",
  };
});
const collection = VRAINS_DATA["/api/collection"];
const data = {
  ...VRAINS_DATA,
  "/api/cards": cards,
  "/api/cards/details": { ...VRAINS_DATA["/api/cards/details"], ...texts },
  "/api/packs": packs,
  "/api/shop": { ...SHOP, packs: packs.map((pack, index) => ({ ...SHOP.packs[index % 4], ...pack, missing: 20 })) },
  "/api/characters": {
    characters: [
      ...VRAINS_DATA["/api/characters"].characters.filter((rival) => rival.era !== "vrains"),
      ...rivals,
    ],
    starters: VRAINS_DATA["/api/characters"].starters,
  },
  "/api/collection": {
    data: cards.map((card) => ({ card_id: card.id, quantity: 1, obtained_at: "2027-01-02T12:00:00Z", new: false })),
    meta: { ...collection.meta, packs: packs.map(({ id }, index) => ({ id, owned: 60 - index, cards: 64, percent: 50 })) },
  },
  "/api/me/profile": {
    ...PROFILE,
    avatars: [
      ...PROFILE.avatars,
      ...rivals.map((rival) => ({ key: `character:${rival.id}`, label: rival.name, era: "vrains", image: rival.signature.image, unlocked: true })),
    ],
  },
  "/api/decks/9": {
    ...VRAINS_DATA["/api/decks/9"],
    cards: links.slice(0, 15).map((card) => ({ card_id: card.id, section: "extra", quantity: 1, destiny: false })),
  },
};

const pick = (button: string, tab: RegExp) => async (page: Page) => {
  await page.getByRole("button", { name: button }).click();
  await page.getByRole("button", { name: tab }).click();
};
const all: [string, string, boolean, ((page: Page) => Promise<unknown>) | undefined, boolean][] = [
  ["capas-loja", "/loja?epoca=vrains", true, undefined, true],
  ["capas-colecao", "/colecao/pacotes?epoca=vrains&ordem=jogo", true, undefined, true],
  ["rivais-1", "/personagens?epoca=vrains", true, undefined, true],
  ["rivais-2", "/personagens?epoca=vrains&grupo=ignis", true, undefined, true],
  ["avatar", "/perfil", true, pick("Trocar avatar", /^VRAINS \d/), false],
  ["verso", "/decks/9", true, pick("Verso", /^VRAINS \d/), false],
  ["visitante", "/", false, undefined, false],
  ["entrar", "/entrar", false, undefined, false],
  ...VRAINS_PAGES.map(([path, name]) => [`tela-${name}`, path, true, undefined, false] as [string, string, boolean, undefined, boolean]),
  ...VRAINS_STATES.slice(0, 3).map((state) => [`tela-${state.name}`, state.path, true, state.open, false] as [string, string, boolean, (page: Page) => Promise<unknown>, boolean]),
];

for (const [name, path, loggedIn, open, fullPage] of all)
  for (const [width, height] of [[1280, 800], [390, 844]] as const)
    test(`${name} ${width}`, async ({ page }) => {
      await page.emulateMedia({ reducedMotion: "reduce" });
      await mockSession(page, { loggedIn, eras: ALL_ERAS });
      await mockApi(page, 0, data);
      await page.route("**/*.webp*", (route) => {
        const code = Number(/(\d+)\.webp/.exec(route.request().url())?.[1]) % 1_000_000_000;
        return route.fulfill({ contentType: "image/jpeg", path: `${process.env["CARTAS"]}/${code}.jpg` }).catch(() => route.abort());
      });
      await page.setViewportSize({ width, height });
      await page.goto(path);
      await page.waitForLoadState("networkidle");
      if (open) await open(page);
      if (fullPage) {
        await page.evaluate(async () => {
          for (let y = 0; y < document.body.scrollHeight; y += 600) {
            scrollTo(0, y);
            await new Promise((resolve) => setTimeout(resolve, 150));
          }
          scrollTo(0, 0);
        });
      }
      await page.waitForTimeout(900);
      await page.screenshot({
        path: `fotos/out/${width}-${name.replace(/[^\p{L}\d]+/gu, "-")}.jpg`,
        type: "jpeg",
        quality: 80,
        fullPage,
      });
    });
