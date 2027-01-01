import { expect, test, type Locator, type Page } from "@playwright/test";
import { apiError, mockSession } from "./support.ts";
import { expectWholeText } from "./cardTextCheck.ts";
import { ERA_DATA, ERA_LOCKED, ERA_MATCH, ERA_SEARCH, openPendulumInHand } from "./eraMocks.ts";
import { FINISHED_MATCH, USABLE_PILES, MATCH, mockApi, openGrave } from "./layoutMocks.ts";

async function openDuel(page: Page, match: object, [width, height]: [number, number]) {
  await page.setViewportSize({ width, height });
  await mockSession(page, { loggedIn: true });
  await mockApi(page, 0, { "/api/matches/5": match });
  await page.goto("/duelo/5");
}

const rowsOf = (items: Locator) =>
  items.evaluateAll((elements) => {
    const rows = new Map<number, DOMRect[]>();
    for (const box of elements.map((element) => element.getBoundingClientRect())) {
      const top = Math.round(box.top);
      rows.set(top, [...(rows.get(top) ?? []), box]);
    }
    return [...rows.values()].map((row) => ({
      count: row.length,
      left: Math.round(Math.min(...row.map((box) => box.left))),
      right: Math.round(Math.max(...row.map((box) => box.right))),
      heights: new Set(row.map((box) => Math.round(box.height))).size,
    }));
  });

async function expectAlignedRows(items: Locator, counts: number[]) {
  const rows = await rowsOf(items);
  expect(rows.map((row) => row.count)).toEqual(counts);
  expect(new Set(rows.map((row) => row.left)).size).toBe(1);
  expect(new Set(rows.map((row) => row.right)).size).toBe(1);
  expect(rows.map((row) => row.heights)).toEqual(counts.map(() => 1));
}

const WITHOUT_ROOM = { ...FINISHED_MATCH, character: undefined, room_code: null };
const NOTHING_UNLOCKED = {
  ...FINISHED_MATCH,
  rewards: { ...FINISHED_MATCH.rewards, unlocked: undefined },
};

for (const [name, match, counts] of [
  ["contra personagem", NOTHING_UNLOCKED, [2, 2]],
  ["liberando outro personagem", FINISHED_MATCH, [1, 2, 2]],
  ["com a sala fechada", WITHOUT_ROOM, [1, 2]],
] as const) {
  test(`no fim do duelo ${name}, os botões enchem as linhas sem sobrar um sozinho`, async ({
    page,
  }) => {
    await openDuel(page, match, [1280, 800]);
    const actions = page.locator(".duel-actions .cta");
    await expect(actions).toHaveCount(counts.reduce((total, count) => total + count, 0));
    await expectAlignedRows(actions, [...counts]);
  });
}

const LAST_PLAY = {
  ...MATCH,
  view: { ...MATCH.view, events: [{ id: 1, type: "summon", controller: 1, code: 46986414 }] },
};

test("nome comprido do rival quebra a linha em vez de cortar o botão da coluna do lado", async ({
  page,
}) => {
  await openDuel(page, LAST_PLAY, [1280, 800]);
  for (const panel of [page.locator(".duel-side"), page.locator(".last-play")]) {
    await expect(panel).toContainText("WWWWWWWWWWWWWWWWWWWW");
    expect(await panel.evaluate((node) => node.scrollWidth - node.clientWidth)).toBe(0);
  }
});

test("o último lance do rival mostra só a carta jogada, sem o verso pequeno de quando não há carta", async ({
  page,
}) => {
  await openDuel(page, LAST_PLAY, [1280, 800]);
  const back = await page
    .locator(".last-play")
    .evaluate((panel) => getComputedStyle(panel, "::before").content);
  expect(back).toBe("none");
});

async function refuseEmote(page: Page) {
  await page.route("**/api/matches/5/emotes", (route) =>
    route.fulfill(apiError(429, "Muitas tentativas. Espere um pouco e tente de novo.")),
  );
  await page.locator(".emote-list button:visible").first().click();
}

for (const size of [
  [1280, 800],
  [844, 390],
] as [number, number][]) {
  test(`frase recusada avisa embaixo dos botões da mesa, sem entortar nenhum, em ${size.join("x")}`, async ({
    page,
  }) => {
    await openDuel(page, MATCH, size);
    const bar = page.locator(".duel-bar");
    await bar.getByRole("button", { name: "Frases" }).click();
    await refuseEmote(page);
    const alert = bar.getByRole("alert");
    await expect(alert).toHaveText("Muitas tentativas. Espere um pouco e tente de novo.");
    await expect(bar.getByRole("status")).toBeInViewport();
    const buttons = bar.locator("button:visible");
    await expectAlignedRows(buttons, [1, 2]);
    const bottoms = await buttons.evaluateAll((all) =>
      all.map((button) => button.getBoundingClientRect().bottom),
    );
    expect(Math.max(...bottoms)).toBeLessThanOrEqual((await alert.boundingBox())?.y ?? 0);
  });
}

test("no celular, o aviso de frase recusada sai de cima dos pontos de vida sozinho", async ({
  page,
}) => {
  await openDuel(page, MATCH, [390, 844]);
  await page.locator(".turn-bar").getByRole("button", { name: "Mais" }).click();
  await refuseEmote(page);
  const alert = page.locator(".turn-bar-error");
  await expect(alert).toBeVisible();
  await alert.evaluate((node) => node.getAnimations().forEach((animation) => animation.finish()));
  await expect(alert).toBeHidden();
});

for (const [width, height] of [
  [1280, 800],
  [390, 844],
] as const) {
  test(`no replay em ${width}x${height}, cada campo fica ao lado do seu nome e nenhum texto sai do botão`, async ({
    page,
  }) => {
    await page.setViewportSize({ width, height });
    await mockSession(page, { loggedIn: true });
    await mockApi(page);
    await page.goto("/duelo/5/replay");
    const buttons = page.locator(".replay-buttons button");
    await expect(buttons).toHaveCount(3);
    await page.evaluate(() => document.fonts.ready);
    const overflow = await buttons.evaluateAll((all) =>
      all.map((button) => button.scrollWidth - button.clientWidth),
    );
    expect(overflow).toEqual([0, 0, 0]);
    for (const label of ["Ir para o turno", "Velocidade"]) {
      const name = await page.getByText(label, { exact: true }).boundingBox();
      const field = await page.getByLabel(label).boundingBox();
      expect(field?.x).toBeGreaterThan(name?.x ?? 0);
      expect(field?.y).toBeLessThan((name?.y ?? 0) + (name?.height ?? 0));
    }
  });
}

for (const [cards, rows] of [
  [7, [4, 3]],
  [6, [3, 3]],
] as const) {
  test(`no celular, escolher entre ${cards} cartas não deixa uma sozinha na última linha`, async ({
    page,
  }) => {
    const hand = Array.from({ length: cards }, (_, sequence) => ({
      code: 46986414,
      controller: 0,
      location: 2,
      sequence,
    }));
    const prompt = { type: "select_card", player: 0, min: 1, max: 1, cards: hand };
    await openDuel(page, { ...MATCH, view: { ...MATCH.view, prompt } }, [390, 844]);
    const picks = page.getByRole("dialog").locator(".picks > li");
    await expect(picks).toHaveCount(cards);
    expect((await rowsOf(picks)).map((row) => row.count)).toEqual(rows);
  });
}

for (const size of [
  [320, 568],
  [390, 844],
  [844, 390],
  [768, 1024],
  [1280, 800],
] as [number, number][]) {
  test(`trocar de pilha não tira nenhum botão do lugar, em ${size.join("x")}`, async ({ page }) => {
    await openDuel(page, USABLE_PILES, size);
    await openGrave(page);
    const dialog = page.getByRole("dialog");
    const owners = dialog.getByRole("group", { name: "De quem são as cartas" }).getByRole("button");
    const piles = dialog.locator(".pile-choices button");
    await expectAlignedRows(owners, [2]);
    await expectAlignedRows(piles, [3]);
    const buttons = [owners.first(), piles.first(), dialog.getByRole("button", { name: "Fechar" })];
    const places = () => Promise.all(buttons.map((button) => button.boundingBox()));
    const before = await places();
    for (const name of ["Banidas 4", "Extra 15", "WWWWWWWWWWWWWWWWWWWW", "Banidas 2", "Você"]) {
      await dialog.getByRole("button", { name }).click();
      expect(await places(), name).toEqual(before);
    }
  });
}

for (const [width, height] of [
  [390, 844],
  [320, 568],
  [844, 390],
  [1280, 800],
] as const) {
  test(`em ${width}x${height}, a carta de Pêndulo da mão mostra os dois textos e os botões de jogar`, async ({
    page,
  }) => {
    await page.setViewportSize({ width, height });
    await mockSession(page, { loggedIn: true });
    await mockApi(page, 0, { ...ERA_DATA, "/api/matches/5": ERA_MATCH });
    await page.goto("/duelo/5");
    await openPendulumInHand(page);
    await expectWholeText(page);
    for (const name of ["Colocar na Zona de Pêndulo", "Cancelar"])
      await expect(page.getByRole("button", { name })).toBeInViewport({ ratio: 1 });
  });

  test(`em ${width}x${height}, escolher entre 12 cartas mostra o texto e o confirmar sem rolar a lista`, async ({
    page,
  }) => {
    await page.setViewportSize({ width, height });
    await mockSession(page, { loggedIn: true });
    await mockApi(page, 0, { ...ERA_DATA, "/api/matches/5": ERA_SEARCH });
    await page.goto("/duelo/5");
    await page.getByRole("radio").first().check();
    const text = page.locator(".card-text");
    const confirm = page.getByRole("button", { name: "Confirmar" });
    await expect(confirm).toBeInViewport({ ratio: 1 });
    await expect(text).toBeInViewport({ ratio: 1 });
    await expectWholeText(page);
    await page.getByRole("radio").nth(1).check();
    await expect(text.getByRole("heading")).toHaveText("Mago Negro");
    expect(await text.evaluate((box) => box.scrollTop)).toBe(0);
    await expect(confirm).toBeInViewport({ ratio: 1 });
  });
}

test("a zona travada por efeito fica riscada no meio dela, dos dois lados (GXP-469)", async ({
  page,
}) => {
  await openDuel(page, ERA_LOCKED, [320, 568]);
  const marks = page.getByRole("img", { name: "Zona travada" });
  for (const [width, height] of [
    [320, 568],
    [390, 844],
    [844, 390],
    [768, 1024],
    [1280, 800],
    [1920, 1080],
  ] as const) {
    await page.setViewportSize({ width, height });
    await expect(marks).toHaveCount(6);
    const found = await marks.evaluateAll((all) =>
      all.map((mark) => {
        const zone = mark.closest<HTMLElement>(".zone");
        const box = zone?.getBoundingClientRect() ?? new DOMRect();
        const cross = mark.querySelector("svg")?.getBoundingClientRect() ?? new DOMRect();
        const x = cross.x + cross.width / 2 - (box.x + box.width / 2);
        const y = cross.y + cross.height / 2 - (box.y + box.height / 2);
        return {
          place: zone?.dataset.place,
          centered: Math.hypot(x, y) < 1,
          inside: cross.width > 10 && cross.width < box.width && cross.height < box.height,
        };
      }),
    );
    expect(
      found.sort((a, b) => String(a.place).localeCompare(String(b.place))),
      `${width}x${height}`,
    ).toEqual(
      ["0-4-0", "0-4-4", "0-8-1", "1-4-1", "1-4-3", "1-8-4"].map((place) => ({
        place,
        centered: true,
        inside: true,
      })),
    );
  }
});
