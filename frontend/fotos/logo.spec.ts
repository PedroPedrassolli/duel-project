import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { expect, test } from "@playwright/test";
import { mockSession } from "../e2e/support.ts";
import { layoutProblems } from "../e2e/layoutCheck.ts";
import { mockApi } from "../e2e/layoutMocks.ts";

type Option = { simbolo: string; nome: string };
const OPTIONS: Record<string, Option | null> = {
  "0": null,
  ...JSON.parse(readFileSync("fotos/opcoes.json", "utf8")),
};
const SIZES = [320, 360, 390, 768, 1280, 1920];

test.use({ bypassCSP: true });
mkdirSync("fotos/out", { recursive: true });

for (const [number, option] of Object.entries(OPTIONS)) {
  for (const loggedIn of [true, false]) {
    const name = `${number}-${loggedIn ? "conta" : "visita"}`;
    test(`topo ${name}`, async ({ browser }) => {
      const report: Record<string, unknown> = {};
      for (const width of SIZES) {
        const context = await browser.newContext({
          bypassCSP: true,
          baseURL: "http://localhost:4173",
          locale: "pt-BR",
          reducedMotion: "reduce",
          deviceScaleFactor: 2,
          viewport: { width, height: 800 },
        });
        const page = await context.newPage();
        await mockSession(page, { loggedIn });
        await mockApi(page);
        await page.goto("/");
        await expect(page.getByRole("heading", { level: 1 })).toBeVisible();
        await expect(page.locator(".brand")).toBeVisible();
        if (option)
          await page.locator(".brand").evaluate((brand, { simbolo, nome }) => {
            brand.innerHTML = simbolo + nome;
          }, option);
        await page.evaluate(() => document.fonts.ready);
        const box = await page.locator(".topbar").boundingBox();
        const brand = await page.locator(".brand").boundingBox();
        report[width] = {
          topo: box?.height,
          marca: brand && [Math.round(brand.width), Math.round(brand.height)],
          problemas: await layoutProblems(page),
        };
        await page.screenshot({
          path: `fotos/out/${name}-${width}.png`,
          clip: { x: 0, y: 0, width, height: Math.ceil(box?.height ?? 57) },
        });
        await context.close();
      }
      writeFileSync(`fotos/out/${name}.json`, JSON.stringify(report));
    });
  }
}
