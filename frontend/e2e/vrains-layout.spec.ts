import { expect, test } from "@playwright/test";
import { expectAccessible, mockSession } from "./support.ts";
import { expectLoaded, layoutProblems, openAndFit } from "./layoutCheck.ts";
import { mockApi } from "./layoutMocks.ts";
import { ALL_ERAS, openFilters, VRAINS_DATA, VRAINS_PAGES, VRAINS_STATES } from "./vrainsMocks.ts";

for (const [path, name] of VRAINS_PAGES) {
  test(`com o VRAINS, ${name} fica inteira em todos os tamanhos`, async ({ page }) => {
    await mockSession(page, { loggedIn: true, eras: ALL_ERAS });
    const missing = await mockApi(page, 0, VRAINS_DATA);
    await openAndFit(page, name, async () => {
      await page.goto(path);
      await expectLoaded(page, missing);
    });
  });
}

for (const [path, name] of [
  ["/", "Início"],
  ["/entrar", "Entrar"],
  ["/cartas", "Cartas"],
] as const) {
  test(`com o VRAINS e sem conta, ${name} fica inteira em todos os tamanhos`, async ({ page }) => {
    await mockSession(page, { eras: ALL_ERAS });
    const missing = await mockApi(page, 0, VRAINS_DATA);
    await openAndFit(page, name, async () => {
      await page.goto(path);
      await expectLoaded(page, missing);
    });
  });
}

for (const state of VRAINS_STATES) {
  test(`${state.name}: nada sai da tela, corta ou fica um em cima do outro`, async ({ page }) => {
    await page.emulateMedia({ reducedMotion: "reduce" });
    await mockSession(page, { loggedIn: true, eras: ALL_ERAS });
    const missing = await mockApi(page, 0, state.overrides);
    await openAndFit(page, state.name, async () => {
      await page.goto(state.path);
      await expectLoaded(page, missing);
      await state.open(page);
    });
  });
}

for (const path of ["/personagens?epoca=vrains", "/desafios", "/cartas", "/colecao/pacotes"]) {
  test(`as abas de ${path} ficam em duas linhas cheias no celular e numa só no computador`, async ({
    page,
  }) => {
    await mockSession(page, { loggedIn: true, eras: ALL_ERAS });
    await mockApi(page, 0, VRAINS_DATA);
    const tabs = page.getByRole("group", { name: "Época", exact: true });
    const lines = () =>
      tabs.evaluate((group) => {
        const box = group.getBoundingClientRect();
        const tabs = [...group.children].map((child) => child.getBoundingClientRect());
        return [...new Set(tabs.map(({ top }) => Math.round(top)))].map((top) => {
          const line = tabs.filter((tab) => Math.round(tab.top) === top);
          const left = Math.min(...line.map((tab) => tab.left)) - box.left;
          const right = box.right - Math.max(...line.map((tab) => tab.right));
          return Math.abs(left - right);
        });
      });
    for (const width of [320, 390, 600]) {
      await page.setViewportSize({ width, height: 844 });
      await page.goto(path);
      await expect(tabs.getByRole("button", { name: /^VRAINS/ })).toBeVisible();
      const found = await lines();
      expect(found, `${width} px`).toHaveLength(2);
      for (const gap of found) expect(gap, `${width} px`).toBeLessThan(1);
    }
    for (const width of [768, 1280]) {
      await page.setViewportSize({ width, height: 800 });
      await page.goto(path);
      await expect(tabs.getByRole("button", { name: /^VRAINS/ })).toBeVisible();
      expect(await lines(), `${width} px`).toHaveLength(1);
    }
  });
}

test("os seis rivais de cada grupo ficam em 3 + 3 no computador e em pares no celular", async ({
  page,
}) => {
  await mockSession(page, { loggedIn: true, eras: ALL_ERAS });
  await mockApi(page, 0, VRAINS_DATA);
  for (const [width, perRow] of [
    [1280, 3],
    [1920, 3],
    [768, 3],
    [390, 2],
  ] as const) {
    await page.setViewportSize({ width, height: 900 });
    await page.goto("/personagens?epoca=vrains");
    const cards = page.locator(".characters > li");
    await expect(cards).toHaveCount(6);
    const tops = await cards.evaluateAll((items) =>
      items.map((item) => item.getBoundingClientRect().top),
    );
    const rows = [...new Set(tops)].map((top) => tops.filter((other) => other === top).length);
    expect(rows, `${width} px`).toEqual(Array(6 / perRow).fill(perRow));
  }
});

test("no computador, a foto de quem tem a cabeça no alto da carta mostra a carta desde cima", async ({
  page,
}) => {
  await mockSession(page, { loggedIn: true, eras: ALL_ERAS });
  await mockApi(page, 0, VRAINS_DATA);
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto("/personagens?epoca=vrains");
  await expect(page.locator(".characters > li")).toHaveCount(6);
  const hidden = await page.locator(".characters > li").evaluateAll((items) =>
    items.map((item) => {
      const art = item.querySelector(".character-art")!.getBoundingClientRect();
      const image = item.querySelector(".character-art img")!.getBoundingClientRect();
      return Math.round(((art.top - image.top) / art.width) * 100);
    }),
  );
  expect(hidden).toEqual([53, 53, 53, 35, 35, 35]);
});

test("com letra grande, as abas e as setas continuam inteiras no celular", async ({ page }) => {
  await mockSession(page, { loggedIn: true, eras: ALL_ERAS });
  await mockApi(page, 0, VRAINS_DATA);
  await page.setViewportSize({ width: 390, height: 844 });
  const browser = await page.context().newCDPSession(page);
  for (const standard of [20, 24]) {
    await browser.send("Page.setFontSizes", { fontSizes: { standard } });
    for (const path of ["/personagens?epoca=vrains", "/colecao/pacotes", "/cartas"]) {
      await page.goto(path);
      await expect(page.getByRole("button", { name: /^VRAINS/ }).first()).toBeVisible();
      expect(await layoutProblems(page), `${path} com ${standard} px`).toEqual([]);
    }
    await openFilters(page);
    expect(await layoutProblems(page), `filtros com ${standard} px`).toEqual([]);
  }
});

test("os filtros com as setas passam na checagem de acessibilidade", async ({ page }) => {
  await mockSession(page, { loggedIn: true, eras: ALL_ERAS });
  await mockApi(page, 0, VRAINS_DATA);
  await page.goto("/cartas");
  await openFilters(page);
  await expectAccessible(page);
});

test("no celular de 390 px, as setas do filtro aparecem inteiras, sem rolar", async ({ page }) => {
  await mockSession(page, { loggedIn: true, eras: ALL_ERAS });
  await mockApi(page, 0, VRAINS_DATA);
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto("/cartas");
  await openFilters(page);
  const hidden = await page
    .getByRole("dialog", { name: "Filtros" })
    .evaluate((sheet) => sheet.scrollHeight - sheet.clientHeight);
  expect(hidden).toBe(0);
});
