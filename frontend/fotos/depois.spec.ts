import { mkdirSync, writeFileSync } from "node:fs";
import { test, type Page } from "@playwright/test";
import { layoutProblems } from "../e2e/layoutCheck.ts";
import { prepare, packs } from "./dados.ts";

const SIZES = [
  [320, 640],
  [360, 739],
  [390, 844],
  [768, 1024],
  [1024, 768],
  [1280, 800],
  [1920, 1080],
] as const;
mkdirSync("fotos/out", { recursive: true });

async function shot(page: Page, name: string, width: number, fullPage = false) {
  await page.waitForLoadState("networkidle");
  await page.waitForTimeout(400);
  const found = await layoutProblems(page).catch((error: Error) => [String(error)]);
  const measures = await page.evaluate(() => ({
    pagina: document.documentElement.scrollHeight,
    primeiro: document.querySelector(".pack-shelf li, .card-grid li")?.getBoundingClientRect().top,
    linha: [...document.querySelectorAll(".pack-shelf li, .card-grid li")].filter(
      (item, _, all) => item.getBoundingClientRect().top === all[0]?.getBoundingClientRect().top,
    ).length,
  }));
  await page.screenshot({ path: `fotos/out/${name}-${width}.jpg`, quality: 78, fullPage });
  writeFileSync(`fotos/out/${name}-${width}.json`, JSON.stringify({ found, ...measures }));
}

for (const [width, height] of SIZES) {
  for (const size of ["vazia", "pequena", "grande"]) {
    test(`${size} ${width}`, async ({ page }) => {
      await prepare(page, size);
      await page.setViewportSize({ width, height });
      await page.goto("/colecao/pacotes");
      await page.locator(".pack-shelf li").first().waitFor();
      await shot(page, `estante-${size}`, width);
      if (size !== "grande") return;
      await page.getByRole("button", { name: /^ZEXAL/ }).click();
      await shot(page, "estante-zexal", width, true);
      const pack = packs.filter((item) => item.era === "zexal")[5];
      const link = page.getByRole("link", { name: new RegExp(`^${pack?.name}`) });
      await link.click();
      await shot(page, "pacote-todas", width);
      await page.getByRole("button", { name: "Faltam", exact: true }).click();
      await shot(page, "pacote-faltam", width);
      await page.getByRole("link", { name: "Todos os pacotes" }).click();
      await page.waitForTimeout(500);
      await page.screenshot({ path: `fotos/out/volta-${width}.jpg`, quality: 78 });
      await page.goto("/colecao");
      await shot(page, "colecao", width);
    });
  }
}
