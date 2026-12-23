import { expect, test, type Page } from "@playwright/test";
import { signIn } from "./support.ts";

const SIZES = [
  ["celular", 390, 844],
  ["computador", 1280, 860],
] as const;

test.skip(!process.env.FOTOS);
test.describe.configure({ mode: "serial" });
test.setTimeout(60_000);

for (const [place, width, height] of SIZES) {
  const photo = async (page: Page, name: string) => {
    await page.waitForLoadState("networkidle");
    await page.waitForTimeout(500);
    await page.screenshot({ path: `fotos/${name}-${place}.jpg`, type: "jpeg", quality: 72 });
  };
  const build = async (page: Page, name: string) => {
    await page.goto("/decks");
    await page.getByRole("button", { name: "Montar deck automático" }).click();
    const dialog = page.getByRole("dialog", { name: "Montar deck automático" });
    await dialog.getByLabel("Nome da carta").fill(name);
    await dialog.getByRole("list", { name: "Suas cartas" }).getByRole("button").first().click();
    await expect(dialog.getByRole("button", { name: "Criar este deck" })).toBeVisible();
    return dialog;
  };

  test(`coleção cheia no ${place}`, async ({ page }) => {
    await page.setViewportSize({ width, height });
    await signIn(page, "zane@example.com");
    await page.goto("/decks");
    await photo(page, "1-decks");
    await page.getByRole("button", { name: "Montar deck automático" }).click();
    await expect(page.getByRole("list", { name: "Suas cartas" })).toBeVisible();
    await photo(page, "2-escolher");
    const dialog = await build(page, "Blue-Eyes White Dragon");
    await photo(page, "3-montado");
    await dialog.getByRole("button", { name: "Criar este deck" }).scrollIntoViewIfNeeded();
    await photo(page, "4-montado-fim");
    await dialog.getByRole("button", { name: /cópia/ }).first().click();
    await photo(page, "5-lendo-carta");
    await page.keyboard.press("Escape");
    await dialog.getByRole("button", { name: "Criar este deck" }).click();
    await expect(page).toHaveURL(/\/decks\/\d+$/);
    await photo(page, "6-criado");
  });

  test(`poucas cartas no ${place}`, async ({ page }) => {
    await page.setViewportSize({ width, height });
    await signIn(page, "atticus@example.com");
    await build(page, "Dark Paladin");
    await photo(page, "7-avisos");
    await page.goto("/decks");
    await page.getByRole("button", { name: "Criar deck novo" }).click();
    await expect(page).toHaveURL(/\/decks\/\d+$/);
    await expect(page.getByRole("heading", { level: 1 })).toBeVisible();
    await page.waitForLoadState("networkidle");
    const chest = page.getByRole("button", { name: "Baú", exact: true });
    if (await chest.isVisible()) await chest.click();
    await page.getByRole("searchbox").first().fill("Trap Hole");
    await page.waitForTimeout(500);
    await page.locator(".chest-grid button").first().click();
    await photo(page, "8-editor-bau");
    const add = page.getByRole("button", { name: /^Pôr/ }).first();
    if (await add.isVisible()) await add.click();
    await page.keyboard.press("Escape");
    const tab = page.getByRole("button", { name: /^Deck/ }).first();
    if (width < 960 && (await tab.isVisible())) await tab.click();
    await photo(page, "9-editor-comecado");
    await page.getByRole("button", { name: "Completar sozinho" }).click();
    await expect(page.getByRole("button", { name: /^Desfazer/ })).toBeVisible();
    await photo(page, "10-editor-completo");
  });
}
