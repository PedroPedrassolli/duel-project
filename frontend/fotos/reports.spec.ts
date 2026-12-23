import { mkdirSync, writeFileSync } from "node:fs";
import { test, type Page } from "@playwright/test";
import { mockSession } from "../e2e/support.ts";
import { layoutProblems } from "../e2e/layoutCheck.ts";
import { mockApi } from "../e2e/layoutMocks.ts";
import { ERA_DATA } from "../e2e/eraMocks.ts";

const FOTO = process.env.FOTO ?? "depois";
const SIZES = [
  [360, 739],
  [1280, 800],
  [1920, 1080],
] as const;
mkdirSync("fotos/out", { recursive: true });

async function shot(page: Page, name: string, width: number, problems: Record<string, string[]>) {
  await page.evaluate(() => document.fonts.ready);
  await page.waitForTimeout(400);
  problems[`${name}-${width}`] = await layoutProblems(page).catch((error: Error) => [String(error)]);
  await page.screenshot({ path: `fotos/out/${FOTO}-${name}-${width}.jpg`, quality: 80 });
}

test("deck edit", async ({ page }) => {
  const problems: Record<string, string[]> = {};
  await mockSession(page, { loggedIn: true, new_eras: true });
  await mockApi(page, 0, ERA_DATA);
  await page.route("**/api/decks/7", (route) =>
    route.request().method() === "PATCH" ? undefined : route.fallback(),
  );
  for (const [width, height] of SIZES) {
    await page.setViewportSize({ width, height });
    await page.goto("/decks/7");
    const deck = page.getByRole("region", { name: "Deck", exact: true });
    await deck.getByRole("button", { name: /^Mago Negro/ }).click();
    await shot(page, "painel-main", width, problems);
    await deck.getByRole("button", { name: /^Dragão da Poeira/ }).click();
    await shot(page, "painel-extra", width, problems);
    await page.getByRole("button", { name: "Tirar uma" }).click();
    await page.getByRole("button", { name: "Fechar" }).click();
    await page.getByRole("button", { name: "Salvar" }).click();
    await shot(page, "salvando", width, problems);
  }
  writeFileSync(`fotos/out/${FOTO}-deck-edit.json`, JSON.stringify(problems, null, 1));
});
