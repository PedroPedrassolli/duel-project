import { mkdirSync, readFileSync } from "node:fs";
import { test, type Page } from "@playwright/test";
import { mockSession } from "../e2e/support.ts";
import { mockApi, PROFILE } from "../e2e/layoutMocks.ts";

type Person = { id: string; name: string; era: string; image: number; cid: number; card: string };
const people = JSON.parse(readFileSync("fotos/personagens.json", "utf8")) as Person[];
const covers = JSON.parse(readFileSync("fotos/capas.json", "utf8")) as [string, string, number, string][];
mkdirSync("fotos/out", { recursive: true });

const beaten = (index: number, person: Person) => index % 26 < 4 || person.era === "zexal";
const characters = people.map((person, index) => ({
  id: person.id,
  position: people.filter((other) => other.era === person.era).indexOf(person) + 1,
  name: person.name,
  era: person.era,
  era_bonus: 50,
  description: "Fótons e Olhos das Galáxias: monstros enormes que chegam cedo e batem com força.",
  group: { id: `g-${person.era}`, name: "Trilha da época", short: "Trilha" },
  deck: "Deck do anime",
  level: 6,
  bonus: 900,
  signature: { id: person.cid, name: person.card, name_pt: person.card, image: person.image },
  wins: beaten(index, person) && person.id !== "kite" ? 2 : 0,
  status: person.id === "kite" ? "unlocked" : beaten(index, person) ? "beaten" : "locked",
  suggested: person.id === "kite",
}));
const avatars = [
  ...PROFILE.avatars,
  ...characters.map((each) => ({
    key: `character:${each.id}`,
    label: each.name,
    era: each.era,
    image: each.signature.image,
    unlocked: each.status === "beaten",
  })),
];
const overrides = {
  "/api/characters": { characters, starters: [] },
  "/api/me/profile": { ...PROFILE, avatars },
};
const button = (name: string) => (page: Page) => page.getByRole("button", { name }).click();
const SCREENS = [
  ["inicio-visitante", "/", false, null],
  ["inicio", "/", true, null],
  ["jogar", "/jogar", true, null],
  ["entrar", "/entrar", false, null],
  ["personagens", "/personagens", true, null],
  ["avatar", "/perfil", true, button("Trocar avatar")],
  ["verso", "/decks/7", true, button("Verso")],
] as const;

for (const [name, path, on, open] of SCREENS)
  for (const [width, height] of [
    [360, 800],
    [1280, 800],
  ] as const)
    test(`foto ${name} ${width}`, async ({ page }) => {
      await page.setViewportSize({ width, height });
      await page.emulateMedia({ reducedMotion: "reduce" });
      await mockSession(page, { loggedIn: on });
      await page.context().unroute(/\.pages\.dev\//);
      await mockApi(page, 0, overrides);
      await page.goto(path);
      await page.waitForLoadState("networkidle");
      if (open) await open(page);
      await page.waitForTimeout(1500);
      await page.screenshot({ path: `fotos/out/${name}-${width}.jpg`, quality: 75, fullPage: !open });
    });

for (const era of ["5ds", "zexal", "arcv"])
  test(`capas ${era}`, async ({ page }) => {
    await page.setViewportSize({ width: 1400, height: 900 });
    const site = (code: number) =>
      code < 1_000_000_000 ? "gx-project-imagens" : "duel-project-imagens";
    const tiles = covers
      .filter(([own]) => own === era)
      .map(
        ([, pack, code, card]) =>
          `<figure><img src="https://${site(code)}.pages.dev/cards/m/${code}.webp"><figcaption><b>${pack}</b><br>${card}</figcaption></figure>`,
      );
    await page.setContent(
      `<style>body{display:grid;grid-template-columns:repeat(10,1fr);gap:8px;font:11px sans-serif}figure{margin:0}img{width:100%}</style>${tiles.join("")}`,
    );
    await page.waitForLoadState("networkidle");
    await page.waitForTimeout(1500);
    await page.screenshot({ path: `fotos/out/capas-${era}.jpg`, quality: 80, fullPage: true });
  });
