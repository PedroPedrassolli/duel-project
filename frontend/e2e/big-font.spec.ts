import { expect, test, type Page } from "@playwright/test";
import { expectAccessible, mockSession } from "./support.ts";
import { ERA_DATA, ERA_MATCH, ERA_SEARCH, openPendulumInHand } from "./eraMocks.ts";
import { MATCH, mockApi } from "./layoutMocks.ts";
import { expectWholeText } from "./cardTextCheck.ts";

async function open(page: Page, path: string, loggedIn: boolean, data = {}) {
  const browser = await page.context().newCDPSession(page);
  await browser.send("Page.setFontSizes", { fontSizes: { standard: 24 } });
  await page.setViewportSize({ width: 390, height: 844 });
  await mockSession(page, { loggedIn });
  await mockApi(page, 0, data);
  await page.goto(path);
  await expect(page.locator("main h1")).toBeVisible();
  expect(await page.evaluate(() => getComputedStyle(document.documentElement).fontSize)).toBe(
    "24px",
  );
}

for (const [path, name, loggedIn] of [
  ["/", "de início", false],
  ["/termos", "dos termos", false],
] as const) {
  test(`com a letra do navegador em "Muito grande", a tela ${name} cabe na largura do celular`, async ({
    page,
  }) => {
    await open(page, path, loggedIn);
    await page.evaluate(() => document.fonts.ready);
    const extra = await page.evaluate(
      () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
    );
    expect(extra).toBe(0);
  });
}

test('com a letra do navegador em "Muito grande", os botões de comprar ficam inteiros dentro do pacote', async ({
  page,
}) => {
  await open(page, "/loja", true);
  const pack = page.locator(".pack-tile").first();
  const right = await pack.evaluate((tile) => tile.getBoundingClientRect().right);
  const buttons = await pack
    .locator(".pack-buy button")
    .evaluateAll((all) => all.map((button) => button.getBoundingClientRect().right));
  expect(buttons.length).toBeGreaterThan(0);
  for (const edge of buttons) expect(edge).toBeLessThan(right);
});

test("o texto comprido da carta na janela do duelo é alcançável pelo teclado", async ({ page }) => {
  await mockSession(page, { loggedIn: true });
  await mockApi(page, 0, { "/api/matches/5": MATCH });
  await page.goto("/duelo/5");
  await page.getByRole("list", { name: "Sua mão" }).getByRole("button").first().click();
  const text = page.getByRole("dialog").getByRole("region", { name: "Mago Negro" });
  await expect(text).toContainText("O mago definitivo");
  await expectAccessible(page);
});

test('com a letra do navegador em "Muito grande", os dois textos da carta de Pêndulo aparecem inteiros', async ({
  page,
}) => {
  await open(page, "/duelo/5", true, { ...ERA_DATA, "/api/matches/5": ERA_MATCH });
  await openPendulumInHand(page);
  await expect(page.getByRole("button", { name: "Colocar na Zona de Pêndulo" })).toBeInViewport({
    ratio: 1,
  });
  await expectWholeText(page);
});

for (const [width, height] of [
  [320, 568],
  [844, 390],
] as const) {
  test(`com a letra "Muito grande" em ${width}x${height}, o botão de confirmar a escolha continua à vista`, async ({
    page,
  }) => {
    await open(page, "/duelo/5", true, { ...ERA_DATA, "/api/matches/5": ERA_SEARCH });
    await page.setViewportSize({ width, height });
    await page.getByRole("radio").first().check();
    await expect(page.getByRole("button", { name: "Confirmar" })).toBeInViewport({ ratio: 1 });
    await expectWholeText(page);
  });
}
