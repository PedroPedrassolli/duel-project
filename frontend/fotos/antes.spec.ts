import { mkdirSync, writeFileSync } from "node:fs";
import { test } from "@playwright/test";
import { prepare, packs } from "./dados.ts";

const SIZES = [
  [360, 739],
  [768, 1024],
  [1280, 800],
  [1920, 1080],
] as const;
mkdirSync("fotos/out", { recursive: true });

for (const size of ["vazia", "pequena", "grande"]) {
  for (const [width, height] of SIZES) {
    test(`${size} ${width}`, async ({ page }) => {
      await prepare(page, size);
      await page.setViewportSize({ width, height });
      await page.goto("/colecao");
      await page.getByText("Por pacote").waitFor();
      await page.waitForLoadState("networkidle");
      const shot = (name: string) =>
        page.screenshot({ path: `fotos/out/antes-${size}-${name}-${width}.jpg`, quality: 75 });
      await shot("fechado");
      await page.getByText("Por pacote").click();
      await page.waitForTimeout(300);
      await shot("aberto");
      const zexal = packs.filter((pack) => pack.era === "zexal")[5];
      const button = page.locator(".pack-progress button", { hasText: zexal?.name ?? "" }).first();
      const before = await page.evaluate(() => ({
        lista: document.querySelector(".pack-progress-box")?.getBoundingClientRect().height,
        pacotes: document.querySelectorAll(".pack-progress button").length,
      }));
      await button.scrollIntoViewIfNeeded();
      await button.click();
      await page.waitForTimeout(1200);
      await shot("tocado");
      const after = await button.evaluate((element) => {
        const box = element.getBoundingClientRect();
        const card = document.querySelector(".card-grid li")?.getBoundingClientRect();
        return { toque: box.top + scrollY, daCarta: card && card.top - box.top, janela: innerHeight };
      });
      writeFileSync(
        `fotos/out/antes-${size}-${width}.json`,
        JSON.stringify({ ...before, ...after }),
      );
    });
  }
}
