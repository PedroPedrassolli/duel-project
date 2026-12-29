import { expect, test } from "@playwright/test";
import { expectAccessible, mockSession } from "./support.ts";

const CHARACTERS = [
  { id: "chumley", name: "Chumley", position: 1, status: "beaten", wins: 1 },
  {
    id: "syrus",
    name: "Syrus",
    position: 2,
    status: "unlocked",
    wins: 0,
    signature: { id: 9, name: "Steamroid", image: 44729197 },
  },
].map((character) => ({
  ...character,
  description: `O deck de ${character.name}.`,
  group: { id: "alunos", name: "Alunos da Academia" },
  deck: `Deck de ${character.name}`,
  bonus: 120,
}));
const room = (code: string, owner: string) => ({
  code,
  owner,
  owner_avatar: owner === "Syrus" ? { key: "yellow" } : null,
  players: 1,
  seats: 2,
  banlist: true,
  destiny_draw: false,
  decision_seconds: 90,
  duel_minutes: null,
});

test("Jogar mostra o próximo personagem e as salas abertas para entrar direto", async ({
  page,
}) => {
  await mockSession(page, { loggedIn: true });
  await page.route("**/api/characters", (route) =>
    route.fulfill({ json: { data: { characters: CHARACTERS } } }),
  );
  const rooms = ["ABC234", "DEF567", "GHJ892", "KLM345"].map((code, index) =>
    room(code, ["Syrus", "Alexis", "Bastion", "Chazz"][index] ?? "Jaden"),
  );
  await page.route("**/api/rooms", (route) => route.fulfill({ json: { data: rooms } }));
  await page.goto("/jogar");

  const main = page.getByRole("main");
  await expect(main.getByRole("heading", { name: "Próximo desafiante: Syrus" })).toBeVisible();
  await expect(main.getByRole("link", { name: "Duelar contra Syrus" })).toHaveAttribute(
    "href",
    "/personagens?duelar=syrus",
  );
  const open = main.getByRole("region", { name: "Salas abertas" });
  await expect(open.getByRole("listitem").filter({ hasText: "Sala de" })).toHaveCount(3);
  await expect(open.getByRole("link", { name: "Sala de Syrus", exact: true })).toHaveAttribute(
    "href",
    "/salas/ABC234",
  );
  await expect(open.getByRole("listitem").first()).toContainText("1 de 2");
  await expect(open.locator(".room-card").first().locator(".avatar-yellow")).toHaveText("S");
  await expect(open.getByRole("link", { name: "Ver as 4 salas" })).toHaveAttribute(
    "href",
    "/salas",
  );
  await expect(open.getByRole("link", { name: "Entrar na sala de Syrus" })).toHaveAttribute(
    "href",
    "/salas/ABC234",
  );
  await expect(main.getByRole("link", { name: "Criar ou entrar" })).toHaveAttribute(
    "href",
    "/salas",
  );
  await expect(main.getByRole("link", { name: "Ver replays" })).toHaveAttribute("href", "/replays");
  const doors = await main
    .locator(".play-doors > li")
    .evaluateAll((items) => items.map((item) => Math.round(item.getBoundingClientRect().top)));
  expect(new Set(doors).size).toBe(1);
  await expectAccessible(page);
});

test("quem está jogando a trilha do ZEXAL recebe o próximo rival dela, e não o primeiro do DM", async ({
  page,
}) => {
  await mockSession(page, { loggedIn: true });
  const rival = (id: string, name: string, era: string, suggested: boolean) => ({
    ...CHARACTERS[1],
    id,
    name,
    era,
    suggested,
  });
  const characters = [rival("tea", "Téa", "dm", false), rival("kite", "Kite", "zexal", true)];
  await page.route("**/api/characters", (route) =>
    route.fulfill({ json: { data: { characters, starters: [] } } }),
  );
  await page.route("**/api/rooms", (route) => route.fulfill({ json: { data: [] } }));

  await page.goto("/jogar");
  await expect(page.getByRole("heading", { name: "Próximo desafiante: Kite" })).toBeVisible();
  await expect(page.getByText("Próximo no ZEXAL")).toBeVisible();
  await page.goto("/personagens");
  await expect(page.getByRole("button", { name: "ZEXAL 0 de 1" })).toHaveAttribute(
    "aria-pressed",
    "true",
  );
});

test("no celular, as portas do Jogar ficam uma embaixo da outra, sem rolar para o lado", async ({
  page,
}) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await mockSession(page, { loggedIn: true });
  await page.route("**/api/characters", (route) =>
    route.fulfill({ json: { data: { characters: CHARACTERS } } }),
  );
  await page.route("**/api/rooms", (route) => route.fulfill({ json: { data: [] } }));
  await page.goto("/jogar");
  await expect(page.locator(".play-doors > li")).toHaveCount(3);

  const doors = await page
    .locator(".play-doors > li")
    .evaluateAll((items) => items.map((item) => item.getBoundingClientRect()));
  expect(doors).toHaveLength(3);
  expect(doors[1]?.top ?? 0).toBeGreaterThanOrEqual(doors[0]?.bottom ?? 0);
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(390);
  await expectAccessible(page);
});

test("sem sala aberta, Jogar manda criar uma", async ({ page }) => {
  await mockSession(page, { loggedIn: true });
  await page.route("**/api/characters", (route) =>
    route.fulfill({ json: { data: { characters: CHARACTERS } } }),
  );
  await page.route("**/api/rooms", (route) => route.fulfill({ json: { data: [] } }));
  await page.goto("/jogar");

  await expect(page.getByText("Nenhuma sala aberta agora.")).toBeVisible();
  await expect(
    page.getByRole("main").getByRole("link", { name: "Crie uma", exact: true }),
  ).toHaveAttribute("href", "/salas");
});

test("depois de vencer todos, Jogar sugere a revanche que dá mais DP, sem link para a própria tela", async ({
  page,
}) => {
  await mockSession(page, { loggedIn: true });
  const beaten = CHARACTERS.map((character, index) => ({
    ...character,
    status: "beaten",
    wins: 3,
    bonus: 1200 * (index + 1),
  }));
  await page.route("**/api/characters", (route) =>
    route.fulfill({ json: { data: { characters: beaten } } }),
  );
  await page.route("**/api/rooms", (route) => route.fulfill({ json: { data: [] } }));
  await page.goto("/jogar");

  const main = page.getByRole("main");
  await expect(
    main.getByRole("heading", { name: "Você venceu todos os personagens" }),
  ).toBeVisible();
  await expect(main.getByText("Toda vitória: +2.400 DP.")).toBeVisible();
  await expect(main.getByRole("link", { name: "Revanche contra Syrus" })).toHaveAttribute(
    "href",
    "/personagens?duelar=syrus",
  );
  await expect(main.getByRole("link", { name: "Duelar com amigos" })).toHaveCount(0);
  await expect(main.getByRole("link", { name: "Todos os bots" })).toHaveAttribute(
    "href",
    "/personagens",
  );
  await expect(main.locator('a[href="/jogar"]')).toHaveCount(0);
  await expectAccessible(page);
});
