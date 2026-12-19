import { readFileSync } from "node:fs";
import { test, type Page } from "@playwright/test";

const FONTS: Record<string, string> = {
  "cinzel.woff2": "node_modules/@fontsource-variable/cinzel/files/cinzel-latin-wght-normal.woff2",
  "oxanium.woff2": "node_modules/@fontsource-variable/oxanium/files/oxanium-latin-wght-normal.woff2",
  "hanken.woff2":
    "node_modules/@fontsource-variable/hanken-grotesk/files/hanken-grotesk-latin-wght-normal.woff2",
};
const TYPES: Record<string, string> = { html: "text/html", css: "text/css", js: "text/javascript" };

async function serve(page: Page) {
  await page.route("https://propostas.gx/**", (route) => {
    const path = new URL(route.request().url()).pathname.slice(1);
    if (path.startsWith("fontes/")) {
      const font = FONTS[path.slice(7)] ?? "";
      return route.fulfill({ body: readFileSync(font), contentType: "font/woff2" });
    }
    const type = TYPES[path.split(".").pop() ?? ""] ?? "text/plain";
    return route.fulfill({ body: readFileSync(`fotos/propostas/${path}`), contentType: type });
  });
}

const SIZES: [string, number, number][] = [
  ["celular", 390, 844],
  ["computador", 1440, 900],
];

for (const name of ["inicio", "personagens", "mesa", "deck"]) {
  test(`proposta ${name}`, async ({ page }) => {
    await serve(page);
    for (const [device, width, height] of SIZES) {
      await page.setViewportSize({ width, height });
      await page.goto(`https://propostas.gx/${name}.html`);
      await page.waitForLoadState("networkidle");
      await page.evaluate(() => document.fonts.ready);
      await page.waitForTimeout(400);
      await page.screenshot({
        path: `fotos/out/proposta-${name}-${device}.png`,
        fullPage: name !== "mesa",
      });
    }
  });
}
