import { expect, test, type Locator, type Page } from "@playwright/test";
import { mockCatalog, mockSession, withoutRealtime } from "./support.ts";

const DRAGON = 89631139;
const MAGE = 46986414;
const REBORN = 83764718;
const CARDS = [
  { id: 1, code: MAGE, name: "Dark Magician", card_type: "Monster", image: MAGE },
  { id: 2, code: DRAGON, name: "Blue-Eyes White Dragon", card_type: "Monster", image: DRAGON },
  { id: 3, code: REBORN, name: "Monster Reborn", card_type: "Spell", image: REBORN },
];
const SCREENS = [
  { width: 1879, height: 914 },
  { width: 360, height: 739 },
];
const EMPTY = [null, null, null, null, null];
const END_TURN = {
  type: "select_idlecmd",
  player: 0,
  summonable: [],
  spsummonable: [],
  repositionable: [],
  msetable: [],
  ssetable: [],
  activatable: [],
  to_bp: false,
  to_ep: true,
};
const QUESTION = { type: "select_yesno", player: 0, text: "Continuar?" };

const monster = (code: number) => ({
  code,
  face_down: false,
  defense: false,
  atk: 2500,
  def: 2000,
});
const row = (cards: Record<number, unknown>) => EMPTY.map((_, index) => cards[index] ?? null);
const at = (controller: number, sequence: number, code = DRAGON) => ({
  controller,
  location: 4,
  sequence,
  position: 1,
  code,
});
const side = (team: number, changes: object = {}) => ({
  team,
  lp: 8000,
  deck: 30,
  extra: 0,
  hand: [],
  monsters: EMPTY,
  spells: EMPTY,
  grave: [],
  banished: [],
  ...(team === 0 && { extra_cards: [] }),
  ...changes,
});

function table(mine: object, theirs: object, view: object = {}, match: object = {}) {
  return {
    id: 5,
    status: "dueling",
    winner_team: null,
    seq: 3,
    you: 0,
    character: "chumley",
    frames: [],
    players: [
      { team: 0, nickname: "JadenYuki" },
      { team: 1, nickname: "Chumley" },
    ],
    view: {
      you: 0,
      turn: 3,
      turn_team: 0,
      phase: "main1",
      waiting_for: 0,
      sides: [side(0, mine), side(1, theirs)],
      events: [],
      prompt: END_TURN,
      ...view,
    },
    ...match,
  };
}

async function openDuel(page: Page, first: object, after: object) {
  await mockSession(page, { loggedIn: true });
  await withoutRealtime(page);
  await mockCatalog(page, { cards: CARDS, details: {} });
  let current = first;
  await page.route("**/api/matches/5", (route) => route.fulfill({ json: { data: current } }));
  await page.route("**/api/matches/5/responses", (route) => {
    current = after;
    return route.fulfill({ json: { data: after } });
  });
  await page.addInitScript(() => {
    const entered: string[] = [];
    Object.assign(window, { entered });
    document.addEventListener("transitionrun", (event) => {
      const card = (event.target as Element).closest(".card");
      const place = card?.closest("[data-place], .hand li")?.getAttribute("data-place") ?? "mão";
      if (card) entered.push(`${place} ${event.propertyName}`);
    });
  });
  await page.goto("/duelo/5");
  await expect(page.locator(".duel-page")).toHaveAttribute("data-motion", /./);
}

const entered = (page: Page) =>
  page.evaluate(() => (window as unknown as { entered: string[] }).entered);

const endTurn = (page: Page) =>
  page
    .locator(".turn-bar .cta")
    .or(page.getByRole("button", { name: "Encerrar o turno" }))
    .first();

async function answerWithClockStopped(page: Page, sign: Locator) {
  await page.clock.install({ time: new Date("2026-12-29T12:00:00Z") });
  await page.clock.pauseAt(new Date("2026-12-29T12:00:01Z"));
  await Promise.all([page.waitForResponse("**/api/matches/5/responses"), endTurn(page).click()]);
  await expect
    .poll(async () => {
      await page.clock.runFor(1);
      return sign.count();
    })
    .toBe(1);
}

const ATTACK = { id: 11, type: "attack", attacker: at(0, 0), target: null };
const DAMAGE = { id: 12, type: "lp", team: 1, kind: "damage", amount: 2500 };
const BEFORE = table({ monsters: row({ 0: monster(DRAGON) }) }, {});
const HIT = [{ monsters: row({ 0: monster(DRAGON) }) }, { lp: 5500 }] as const;

for (const viewport of SCREENS) {
  const size = `${viewport.width}x${viewport.height}`;

  test(`em ${size}, a pergunta espera o ataque terminar, e recarregar não espera de novo`, async ({
    page,
  }) => {
    await page.setViewportSize(viewport);
    await openDuel(
      page,
      BEFORE,
      table(...HIT, { events: [ATTACK, DAMAGE], prompt: QUESTION }, { seq: 4 }),
    );
    await answerWithClockStopped(page, page.locator(".attack-arrow"));

    const question = page.getByRole("dialog", { name: "Continuar?" });
    await expect(page.locator('[data-lp="1"] .lp-change')).toHaveText("−2.500");
    await page.clock.runFor(800);
    await expect(question).toBeHidden();
    await page.clock.runFor(100);
    await expect(question).toBeVisible();

    await page.clock.resume();
    await page.reload();
    await expect(question).toBeVisible();
  });

  test(`em ${size}, o golpe final aparece antes do resultado`, async ({ page }) => {
    await page.setViewportSize(viewport);
    await openDuel(
      page,
      BEFORE,
      table(
        HIT[0],
        { lp: 0 },
        { events: [ATTACK, DAMAGE], prompt: undefined },
        { seq: 4, status: "finished", winner_team: 0, finish_reason: "duel" },
      ),
    );
    await answerWithClockStopped(page, page.locator(".attack-arrow"));

    const result = page.getByRole("dialog", { name: "Você venceu!" });
    await page.clock.runFor(800);
    await expect(result).toBeHidden();
    await page.clock.runFor(100);
    await expect(result).toBeVisible();
  });
}

test("a pergunta espera a moeda mostrar o lado, e Responder não espera", async ({ page }) => {
  const coin = { id: 11, type: "coin", team: 0, results: [1] };
  await openDuel(page, BEFORE, table({}, {}, { events: [coin], prompt: QUESTION }, { seq: 4 }));
  await answerWithClockStopped(page, page.locator(".coin-toss"));

  const question = page.getByRole("dialog", { name: "Continuar?" });
  await expect(page.locator(".coin-toss")).toHaveText("JadenYukiCara");
  await page.clock.runFor(1400);
  await expect(question).toBeHidden();
  await page.getByRole("button", { name: "Responder: Continuar?" }).click();
  await expect(question).toBeVisible();
});

test("Pular abre a pergunta na hora e não toca o que foi pulado", async ({ page }) => {
  const summon = { id: 10, type: "summon", kind: "normal", ...at(1, 2) };
  const theirAttack = { id: 11, type: "attack", attacker: at(1, 2), target: null };
  const hurt = { id: 12, type: "lp", team: 0, kind: "damage", amount: 2500 };
  const theirs = { monsters: row({ 2: monster(DRAGON) }) };
  const final = table({ lp: 5500 }, theirs, {
    events: [summon, theirAttack, hurt],
    prompt: QUESTION,
  });
  const frames = [
    { step: 4, view: { ...table({}, theirs, { events: [summon] }).view, prompt: undefined } },
    { step: 5, view: { ...final.view, events: [theirAttack, hurt], prompt: undefined } },
  ];
  await openDuel(page, BEFORE, { ...final, seq: 4, frames });
  const skip = page.getByRole("button", { name: "Pular a jogada de Chumley" });
  await answerWithClockStopped(page, skip);

  await skip.click();
  await expect(page.getByRole("dialog", { name: "Continuar?" })).toBeVisible();
  await expect(page.locator(".attack-arrow, .lp-change")).toHaveCount(0);
});

test("o monstro que ataca e morre na batalha também tem a seta", async ({ page }) => {
  const battle = { id: 11, type: "attack", attacker: at(0, 0, MAGE), target: at(1, 3) };
  const theirs = { monsters: row({ 3: monster(DRAGON) }) };
  await openDuel(
    page,
    table({ monsters: row({ 0: monster(MAGE) }) }, theirs),
    table({ grave: [{ code: MAGE }] }, theirs, { events: [battle] }, { seq: 4 }),
  );
  const head = page.locator(".attack-arrow .arrow-head");
  await answerWithClockStopped(page, head);

  const [x = 0, y = 0] = ((await head.getAttribute("d")) ?? "").match(/-?\d+/g)?.map(Number) ?? [];
  const aim = await page.locator('[data-place="1-4-3"]').boundingBox();
  expect(Math.abs(x - ((aim?.x ?? 0) + (aim?.width ?? 0) / 2))).toBeLessThan(2);
  expect(Math.abs(y - ((aim?.y ?? 0) + (aim?.height ?? 0) / 2))).toBeLessThan(2);
});

test("entra animada a carta nova na zona ocupada e na mão, e a que ficou não repete", async ({
  page,
}) => {
  await openDuel(
    page,
    table(
      { hand: [{ code: REBORN }, { code: DRAGON }], monsters: row({ 2: monster(MAGE) }) },
      { monsters: row({ 1: { face_down: true, defense: true } }) },
    ),
    table(
      { hand: [{ code: DRAGON }, { code: MAGE }], monsters: row({ 2: monster(DRAGON) }) },
      { monsters: row({ 1: { face_down: true, defense: true } }) },
      { prompt: { type: "select_card", player: 0, min: 1, max: 1, cards: [at(1, 1, 0)] } },
      { seq: 4 },
    ),
  );
  await endTurn(page).click();

  await expect(page.getByRole("button", { name: "Carta virada para baixo" })).toBeAttached();
  await expect
    .poll(async () => (await entered(page)).filter((line) => line.endsWith("scale")).sort())
    .toEqual(["0-4-2 scale", "mão scale"]);
});

test("com o mouse na borda de baixo, a carta da mão sobe e fica parada", async ({ page }) => {
  await page.setViewportSize({ width: 1879, height: 914 });
  const hand = [REBORN, DRAGON, MAGE].map((code) => ({ code }));
  await openDuel(page, table({ hand }, {}), BEFORE);
  const slot = page.locator(".side:not(.opponent) .hand li").nth(1);
  const card = slot.locator(".card");
  const rest = await card.boundingBox();
  if (!rest) throw new Error("a carta não apareceu");
  await page.mouse.move(rest.x + rest.width / 2, rest.y + rest.height - 3);
  await expect.poll(async () => Math.round(rest.y - ((await card.boundingBox())?.y ?? 0))).toBe(8);
  await page.mouse.move(rest.x + rest.width / 2 + 1, rest.y + rest.height - 3);
  const steady = await slot.evaluate(async (element) => {
    const seen = new Set<boolean>();
    for (let frame = 0; frame < 30; frame += 1) {
      await new Promise(requestAnimationFrame);
      seen.add(element.matches(":hover"));
    }
    return [...seen];
  });
  expect(steady).toEqual([true]);
  expect(Math.round(rest.y - ((await card.boundingBox())?.y ?? 0))).toBe(8);
});

test("com menos movimento no aparelho, tudo aparece sem se deslocar, e os Ajustes avisam", async ({
  page,
}) => {
  await page.emulateMedia({ reducedMotion: "reduce" });
  await openDuel(
    page,
    table({ hand: [{ code: MAGE }] }, {}),
    table(
      { monsters: row({ 0: monster(DRAGON) }) },
      { lp: 5500 },
      { events: [ATTACK] },
      { seq: 4 },
    ),
  );
  const arrow = page.locator(".attack-arrow");
  await answerWithClockStopped(page, arrow);

  await expect(arrow).toHaveCSS("animation-name", "attack-arrow");
  await expect(arrow.locator(".arrow-line")).toHaveCSS("animation-name", "none");
  expect(await entered(page)).toEqual(["0-4-0 opacity"]);

  await page.getByRole("button", { name: "Ajustes", exact: true }).click();
  const settings = page.getByRole("dialog", { name: "Ajustes da mesa" });
  const note = settings.getByText("Os efeitos de animação estão desligados no seu aparelho.");
  await expect(note).toBeVisible();
  await settings.getByLabel("Animações").selectOption("Desligadas");
  await expect(note).toHaveCount(0);
});

const LAST_OF_TURN_1 = { id: 3, type: "summon", kind: "normal", ...at(1, 1) };
const REPLAY_TURNS = [
  [
    { step: 0, view: table({}, {}, { turn: 1, events: [{ id: 1, type: "turn", team: 1 }] }).view },
    {
      step: 1,
      view: table(
        {},
        { monsters: row({ 1: monster(DRAGON) }) },
        { turn: 1, events: [LAST_OF_TURN_1] },
      ).view,
    },
  ],
  [
    { step: 2, view: table({}, {}, { turn: 2, events: [{ id: 4, type: "turn", team: 0 }] }).view },
    { step: 3, view: table(...HIT, { turn: 2, events: [ATTACK, DAMAGE] }).view },
  ],
].map((frames) => frames.map(({ step, view }) => ({ step, view: { ...view, prompt: undefined } })));

async function openReplay(page: Page) {
  await mockSession(page, { loggedIn: true });
  await mockCatalog(page, { cards: CARDS, details: {} });
  let release = () => {};
  const released = new Promise<void>((resolve) => (release = resolve));
  await page.route("**/api/matches/5/replay*", async (route) => {
    const turn = Number(new URL(route.request().url()).searchParams.get("turn"));
    if (turn === 2) await released;
    const { players } = BEFORE;
    const data = { id: 5, turn, turns: 2, you: 0, players, frames: REPLAY_TURNS[turn - 1] };
    await route.fulfill({ json: { data } });
  });
  await page.goto("/duelo/5/replay");
  await expect(page.getByText("Lance 1 de 2")).toBeVisible();
  return release;
}

test("no replay, avançar toca o ataque e o dano; voltar, não", async ({ page }) => {
  const load = await openReplay(page);
  const next = page.getByRole("button", { name: "Próximo" });
  const effects = page.locator(".attack-arrow, .lp-change");
  await next.click();
  await expect(page.getByText("Lance 2 de 2")).toBeVisible();

  await next.click();
  const summoned = page.getByRole("button", { name: /^Blue-Eyes White Dragon/ });
  await expect(page.getByText("Turno 2 de 2", { exact: true })).toBeVisible();
  await expect(summoned).toBeVisible();
  load();
  await expect(summoned).toHaveCount(0);

  await next.click();
  await expect(effects).toHaveCount(2);
  await page.getByRole("button", { name: "Anterior" }).click();
  await expect(effects).toHaveCount(0);
  await next.click();
  await expect(effects).toHaveCount(2);
});

test("no replay, as animações desligadas valem", async ({ page }) => {
  await page.addInitScript(() => localStorage.setItem("gx-animacoes-do-duelo", "off"));
  const load = await openReplay(page);
  load();
  await page.getByLabel("Ir para o turno").selectOption("2");
  await expect(page.getByText("Turno 2 de 2", { exact: true })).toBeVisible();
  await page.getByRole("button", { name: "Próximo" }).click();
  await expect(page.getByText("Lance 2 de 2")).toBeVisible();
  await expect(page.locator(".attack-arrow, .lp-change")).toHaveCount(0);
});
