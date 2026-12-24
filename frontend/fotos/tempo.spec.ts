import { mkdirSync } from "node:fs";
import { test } from "@playwright/test";
import { prepare } from "./dados.ts";

mkdirSync("fotos/out", { recursive: true });
const PAGES = { loja: "/loja", personagens: "/personagens", deck: "/decks/7", conversor: "/loja/conversor", cartas: "/cartas" };

for (const [port, when] of [["4173", "depois"], ["4174", "antes"]]) {
  for (const width of [360, 1280]) {
    for (const [name, path] of Object.entries(PAGES)) {
      test(`${when} ${name} ${width}`, async ({ page }) => {
        await page.emulateMedia({ reducedMotion: "reduce" });
        await prepare(page, "grande");
        await page.setViewportSize({ width, height: 900 });
        await page.goto(`http://localhost:${port}${path}`);
        await page.waitForLoadState("networkidle");
        await page.evaluate(() => document.fonts.ready);
        await page.waitForTimeout(500);
        await page.screenshot({ path: `fotos/out/igual-${name}-${width}-${when}.png`, fullPage: name !== "cartas" });
      });
    }
  }
}
