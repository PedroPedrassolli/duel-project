import { expect, test, type Page } from "@playwright/test";
import { LINK_CARDS } from "./linkCards.ts";
import { TABLES } from "./linkTables.ts";
import { layoutProblems } from "./layoutCheck.ts";
import { mockApi } from "./layoutMocks.ts";
import { expectAccessible, mockSession } from "./support.ts";

type Table = keyof typeof TABLES;

async function openTable(page: Page, table: Table, replies: Table[] = [], view: object = {}) {
  const sent: unknown[] = [];
  const match = { ...TABLES[table], view: { ...TABLES[table].view, ...view } };
  await mockSession(page, { loggedIn: true });
  await mockApi(page, 0, { "/api/matches/8": match, "/api/cards": LINK_CARDS });
  await page.route("**/api/matches/8/responses", (route) => {
    sent.push((route.request().postDataJSON() as { response: unknown }).response);
    const next = TABLES[replies.shift() ?? table];
    return route.fulfill({ json: { data: { ...next, seq: 1000 + sent.length } } });
  });
  await page.goto("/duelo/8");
  await expect(page.locator(".extra-zones")).toBeVisible();
  return sent;
}

const mine = (page: Page, name: string) =>
  page.locator(".side:not(.opponent) .monster-row, .extra-zones").getByRole("button", { name });
const marked = (page: Page) =>
  page.locator("[data-pointed]").evaluateAll((zones) => zones.map((zone) => zone.dataset.place));

test("a Invocação-Link sai do Extra, escolhe as matérias na mesa e soma o que cada uma vale", async ({
  page,
}) => {
  const sent = await openTable(page, "invocar", [
    "materias0",
    "materias1",
    "materiasProntas",
    "materias1",
    "materiasProntas",
  ]);
  await page.getByRole("button", { name: /^Seu Extra/ }).click();
  await page.getByRole("button", { name: /Transcodificar Transmissor.*Usar/ }).click();
  await page.getByRole("button", { name: "Fazer a Invocação-Link" }).click();

  const task = page.locator(".turn-task");
  await expect(task).toContainText("Soma 0 de 3");
  await expect(page.getByRole("dialog")).toHaveCount(0);
  await expect(page.getByRole("button", { name: "Invocar", exact: true })).toBeDisabled();

  await mine(page, "Codificar Transmissor").click();
  await expect(task).toContainText("Soma 2 de 3");
  await mine(page, "Senhor Balanceamento").click();
  await expect(task).toContainText("Soma 3 de 3");
  await expect(mine(page, "Senhor Balanceamento")).toHaveAccessibleName(/escolhida$/);
  await expectAccessible(page);

  await page.getByRole("button", { name: "Tirar Senhor Balanceamento" }).click();
  await expect(task).toContainText("Soma 2 de 3");
  await mine(page, "Senhor Balanceamento").click();
  await page.getByRole("button", { name: "Invocar", exact: true }).click();
  await expect
    .poll(() => sent)
    .toEqual([
      { command: "spsummon", index: 0 },
      { index: 3 },
      { index: 1 },
      { index: 3 },
      { index: 1 },
      { index: -1 },
    ]);
});

test("a zona sugerida já mostra o Link e para onde ele aponta; tocar em outra muda, e confirmar põe", async ({
  page,
}) => {
  const sent = await openTable(page, "zonaLinkDuas");
  const left = page.getByRole("button", { name: "Zona de Monstros Adicional da esquerda" });
  const right = page.getByRole("button", { name: "Zona de Monstros Adicional da direita" });
  await expect(left).toHaveAttribute("aria-pressed", "true");
  expect((await marked(page)).sort()).toEqual(["0-4-3", "1-4-0", "1-4-2"]);
  await expectAccessible(page);

  await right.click();
  await expect(right).toHaveAttribute("aria-pressed", "true");
  expect((await marked(page)).sort()).toEqual(["0-4-1", "1-4-2", "1-4-4"]);
  expect(sent).toEqual([]);

  await page.getByRole("button", { name: "Pôr aqui" }).click();
  await expect.poll(() => sent).toEqual([{ places: [1, 4, 6] }]);
});

test("tocar de novo na zona escolhida também confirma", async ({ page }) => {
  const sent = await openTable(page, "zonaComum");
  const zone = page.getByRole("button", { name: "Sua zona de monstro, 5ª da esquerda" });
  await zone.click();
  await zone.click();
  await expect.poll(() => sent).toEqual([{ places: [1, 4, 4] }]);
});

test("a corrente fica entre as zonas adicionais e abre a lista inteira", async ({ page }) => {
  await openTable(page, "corrente9");
  await page.getByRole("button", { name: /^Corrente com 9 elos/ }).click();
  await expect(page.getByRole("dialog", { name: "Corrente" }).getByRole("listitem")).toHaveCount(9);
});

test("o detalhe do Link diz para quem ele aponta, e o do rival fica de cabeça para baixo", async ({
  page,
}) => {
  await openTable(page, "rival");
  await mine(page, "Decodificar Transmissor").click();
  await expect(page.locator(".detail-now")).toHaveText(
    "Aponta para: Senhor Balanceamento, Codificar Gerador e 1 zona vazia.",
  );
  await expect(page.locator(".extra-zone.theirs > .card")).toHaveCSS("rotate", "180deg");
});

test("dois Links que apontam um para o outro dizem isso no detalhe, e o apontado diz por quem", async ({
  page,
}) => {
  await openTable(page, "ligacaoMutua");
  await mine(page, "Dragão Firewall").first().click();
  await expect(page.locator(".detail-now")).toContainText("Co-linkado com: Dragão Firewall.");
  await mine(page, "Senhor Balanceamento").first().click();
  await expect(page.locator(".detail-now")).toHaveText("Apontada por: Dragão Firewall.");
});

test("a magia aparece na zona sugerida, e tocar em outra muda", async ({ page }) => {
  const sent = await openTable(page, "zonaMagia");
  const last = page.getByRole("button", { name: /^Sua zona de magia e armadilha, 5ª/ });
  const first = page.getByRole("button", { name: /^Sua zona de magia e armadilha, 1ª/ });
  await expect(last).toHaveAttribute("aria-pressed", "true");
  await expect(page.locator('[data-place="1-8-4"] .card.ghost')).toBeVisible();
  await first.click();
  await expect(page.locator('[data-place="1-8-0"] .card.ghost')).toBeVisible();
  await page.getByRole("button", { name: "Pôr aqui" }).click();
  await expect.poll(() => sent).toEqual([{ places: [1, 8, 0] }]);
});

test("a linha do equipamento chega ao meio da zona adicional, sua e do rival, nos 12 tamanhos", async ({
  page,
}) => {
  await openTable(page, "equipadas");
  for (const [width, height] of [
    [320, 568],
    [360, 640],
    [390, 844],
    [412, 915],
    [600, 960],
    [844, 390],
    [768, 1024],
    [1024, 768],
    [1100, 800],
    [1280, 800],
    [1440, 900],
    [1920, 1080],
  ] as const) {
    await page.setViewportSize({ width, height });
    await expect
      .poll(
        () =>
          page.locator(".link-lines circle").evaluateAll((ends) =>
            ["1-4-5", "0-4-5"].map((place) => {
              const zone = document.querySelector(`[data-place="${place}"]`);
              const box = zone?.getBoundingClientRect() ?? new DOMRect();
              return ends.some((end) => {
                const dot = end.getBoundingClientRect();
                const x = dot.x + dot.width / 2 - (box.x + box.width / 2);
                const y = dot.y + dot.height / 2 - (box.y + box.height / 2);
                return Math.hypot(x, y) < 2;
              });
            }),
          ),
        { message: `${width}x${height}` },
      )
      .toEqual([true, true]);
  }
});

test("zona travada por efeito fica riscada dos dois lados, também a zona adicional", async ({
  page,
}) => {
  await openTable(page, "zonasTravadas");
  const places = await page
    .getByRole("img", { name: "Zona travada" })
    .evaluateAll((marks) => marks.map((mark) => mark.closest<HTMLElement>(".zone")?.dataset.place));
  expect(places.sort()).toEqual(["0-4-3", "0-8-0", "1-4-2", "1-4-5"]);
});

test("Pêndulo do Extra sem zona livre diz o porquê, inteiro, no computador e no celular", async ({
  page,
}) => {
  const reason = "Pêndulo do Extra sem zona adicional nem seta livre.";
  await openTable(page, "penduloSemZona");
  await expect(page.locator(".turn-actions")).toContainText(reason);
  for (const [width, height] of [
    [320, 568],
    [390, 844],
    [844, 390],
  ] as const) {
    await page.setViewportSize({ width, height });
    const line = page.locator(".turn-bar-line, .turn-actions .turn-note").getByText(reason);
    await expect(line).toBeVisible();
    expect(await line.evaluate((node) => node.scrollHeight - node.clientHeight)).toBeLessThan(2);
  }
});

test("no celular, o combate e o lance do rival aparecem na barra, sem mexer na mesa", async ({
  page,
}) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await openTable(page, "ataque");
  await expect(page.locator(".turn-bar-line")).toHaveText(
    "Destruída: Dispositivo Ciberso. Você perdeu 1.100 PV.",
  );
});

test("o ataque entre as zonas adicionais desenha a seta até quem saiu da mesa", async ({
  page,
}) => {
  await page.addInitScript(() => {
    Object.assign(window, { attackArrows: 0 });
    new MutationObserver((changes) => {
      for (const node of changes.flatMap((change) => [...change.addedNodes]))
        if (node instanceof SVGElement && node.classList.contains("attack-arrow"))
          Object.assign(window, {
            attackArrows: (window as unknown as { attackArrows: number }).attackArrows + 1,
          });
    }).observe(document, { childList: true, subtree: true });
  });
  await openTable(page, "cheia", ["ataqueExtra"]);
  await page.getByRole("button", { name: "Ir para a Batalha" }).click();
  await expect
    .poll(() => page.evaluate(() => (window as unknown as { attackArrows: number }).attackArrows))
    .toBe(1);
});

test("com a corrente cheia, a mesa cabe inteira no celular deitado, sem encostar na borda", async ({
  page,
}) => {
  await openTable(page, "corrente9");
  for (const [width, height] of [
    [667, 375],
    [740, 360],
    [844, 390],
    [932, 430],
  ] as const) {
    await page.setViewportSize({ width, height });
    const left = await page.locator(".board").evaluate((board) => {
      const parts = [...board.querySelectorAll(":scope > .side > *, :scope > .extra-row")];
      const bottom = Math.max(...parts.map((part) => part.getBoundingClientRect().bottom));
      return board.getBoundingClientRect().bottom - bottom;
    });
    expect(left, `${width}x${height}`).toBeGreaterThan(3);
  }
});

test("o marcador e o selo de negada não cobrem o ATK do Link, nem no celular deitado", async ({
  page,
}) => {
  await openTable(page, "selos");
  const links = page.locator(".zone:has(> .link-arrows):has(> .card-stats)");
  await expect(links).toHaveCount(3);
  for (const [width, height] of [
    [320, 568],
    [390, 844],
    [568, 320],
    [667, 375],
    [844, 390],
    [932, 430],
    [1280, 800],
  ] as const) {
    await page.setViewportSize({ width, height });
    const covered = await links.evaluateAll((zones) =>
      zones.flatMap((zone) => {
        const box = (part: Element) => part.getBoundingClientRect();
        const attack = box(zone.querySelector(":scope > .card-stats")!);
        return [...zone.querySelectorAll(":scope > :is(.card-counters, .card-negated)")]
          .filter((seal) => box(seal).bottom - attack.top > 3)
          .map((seal) => `${seal.textContent} sobre ${attack.height}px de ATK`);
      }),
    );
    expect(covered, `${width}x${height}`).toEqual([]);
  }
});

test("histórico comprido rola junto com a coluna do lado, sem uma rolagem dentro da outra", async ({
  page,
}) => {
  const events = Array.from({ length: 40 }, (_, index) => ({
    id: index + 1,
    type: "turn",
    team: index % 2,
  }));
  await openTable(page, "cheia", [], { events });
  for (const [width, height] of [
    [1280, 720],
    [1440, 900],
    [844, 390],
  ] as const) {
    await page.setViewportSize({ width, height });
    await expect(page.locator(".duel-side .duel-log li")).toHaveCount(40);
    expect(await layoutProblems(page), `${width}x${height}`).toEqual([]);
  }
});

test("monstros em defesa lado a lado não se encostam", async ({ page }) => {
  const defender = { code: 60018643, face_down: false, defense: true, atk: 1000, def: 1000 };
  const sides = TABLES.cheia.view.sides.map((side) => ({
    ...side,
    monsters: Array(7).fill(defender, 0, 5).fill(null, 5),
  }));
  await openTable(page, "cheia", [], { sides });
  for (const [width, height] of [
    [360, 640],
    [390, 844],
    [768, 1024],
  ] as const) {
    await page.setViewportSize({ width, height });
    const cards = await page
      .locator(".side:not(.opponent) .monster-row .card.defense")
      .evaluateAll((all) =>
        all.map((card) => card.getBoundingClientRect()).map(({ left, right }) => [left, right]),
      );
    expect(cards).toHaveLength(5);
    for (const [index, [left = 0]] of cards.entries())
      expect(left, `${width}x${height}`).toBeGreaterThanOrEqual(cards[index - 1]?.[1] ?? 0);
  }
});

test("duelo sem Link fica com a mesa de sempre, sem as zonas adicionais", async ({ page }) => {
  await mockSession(page, { loggedIn: true });
  await mockApi(page, 0, { "/api/matches/8": TABLES.semLink, "/api/cards": LINK_CARDS });
  await page.goto("/duelo/8");
  await expect(page.locator(".phase-slot")).toBeVisible();
  await expect(page.locator(".extra-zones")).toHaveCount(0);
});
