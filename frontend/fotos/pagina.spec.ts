import { mkdirSync, writeFileSync } from "node:fs";
import { test } from "@playwright/test";

mkdirSync("fotos/out", { recursive: true });

for (const width of [360, 390, 768, 1280])
  test(`página ${width}`, async ({ page }) => {
    await page.setViewportSize({ width, height: 900 });
    await page.goto(`file://${process.cwd()}/fotos/pagina.html`);
    const wide = await page.evaluate(() => [
      document.documentElement.scrollWidth,
      ...[...document.querySelectorAll("body *:not(svg *)")]
        .filter((element) => element.getBoundingClientRect().right > innerWidth + 1)
        .map((element) => `${element.tagName}.${element.getAttribute("class")}`),
    ]);
    writeFileSync(`fotos/out/pagina-${width}.json`, JSON.stringify(wide));
    await page.screenshot({ path: `fotos/out/pagina-${width}.png`, fullPage: true });
  });
