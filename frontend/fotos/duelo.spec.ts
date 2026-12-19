import { expect, test, type Locator, type Page, type Route } from "@playwright/test";
import {
  expectAccessible,
  mockSession,
  apiError,
  mockCatalog,
  withoutRealtime,
} from "../e2e/support.ts";

const CARDS = [
  {
    id: 1,
    code: 46986414,
    name: "Dark Magician",
    name_pt: "Mago Negro",
    card_type: "Monster",
    image: 46986414,
  },
  { id: 2, code: 89631139, name: "Blue-Eyes White Dragon", card_type: "Monster", image: 89631139 },
  {
    id: 3,
    code: 83764718,
    name: "Monster Reborn",
    name_pt: "Renascer do Monstro",
    card_type: "Spell",
    image: 83764718,
  },
  { id: 4, code: 22702055, name: "Umi", card_type: "Spell", image: 22702055 },
];
const DETAILS = {
  1: { text: "O mago supremo.", source: "https://yugipedia.com" },
  2: { text: "Um dragão lendário.", source: "https://yugipedia.com" },
  3: { text: "Escolha 1 monstro em qualquer Cemitério.", source: "https://yugipedia.com" },
};

const STATE = {
  id: 5,
  status: "dueling",
  winner_team: null as number | null,
  seq: 3,
  you: 0,
  players: [
    { team: 0, nickname: "JadenYuki" },
    { team: 1, nickname: "Syrus" },
  ],
  view: {
    you: 0,
    turn: 3,
    turn_team: 1,
    phase: "battle",
    waiting_for: 1,
    sides: [
      {
        team: 0,
        lp: 6500,
        deck: 30,
        extra: 0,
        hand: [{ code: 46986414 }],
        monsters: [
          { code: 89631139, face_down: false, defense: false, atk: 3000, def: 2500 },
          null,
          null,
          null,
          null,
        ],
        spells: [{ code: 83764718, face_down: true, defense: false }, null, null, null, null],
        grave: [{ code: 46986414 }],
        banished: [],
        extra_cards: [],
      },
      {
        team: 1,
        lp: 8000,
        deck: 31,
        extra: 1,
        hand: [{ hidden: true }, { hidden: true }, { hidden: true }],
        monsters: [null, { face_down: true, defense: true }, null, null, null],
        spells: [null, null, null, null, null],
        grave: [],
        banished: [],
      },
    ],
  },
};

async function mockMatch(page: Page) {
  let current = structuredClone(STATE);
  await withoutRealtime(page);
  await mockCatalog(page, { cards: CARDS, details: DETAILS });
  await page.route("**/api/matches/5", (route) => route.fulfill({ json: { data: current } }));
  return { set: (next: unknown) => (current = next as typeof STATE) };
}

test.beforeEach(async ({ page }) => mockSession(page, { loggedIn: true }));

const WIDTHS_FOTO: [string, number, number][] = [
  ["celular", 390, 844],
  ["computador", 1440, 900],
];
async function foto(page: Page, name: string, full = true) {
  await page.waitForLoadState("networkidle");
  await page.waitForTimeout(600);
  await page.screenshot({ path: `fotos/out/${name}.png`, fullPage: full });
}

test("foto da mesa", async ({ page }) => {
  await mockMatch(page);
  for (const [device, width, height] of WIDTHS_FOTO) {
    await page.setViewportSize({ width, height });
    await page.goto("/duelo/5");
    await expect(page.getByText("Turno 3, vez de Syrus")).toBeVisible();
    await foto(page, `Mesa-${device}`, false);
  }
});
