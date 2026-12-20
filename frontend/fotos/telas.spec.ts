import { mkdirSync, writeFileSync } from "node:fs";
import { expect, test } from "@playwright/test";
import { mockSession } from "../e2e/support.ts";
import { expectLoaded, layoutProblems } from "../e2e/layoutCheck.ts";
import { PAGES, STATES, mockApi } from "../e2e/layoutMocks.ts";

const SIZES = [
  [320, 640],
  [360, 800],
  [412, 915],
  [1280, 800],
] as const;
const slug = (text: string) =>
  text
    .normalize("NFD")
    .replace(/[^\w ]/g, "")
    .trim()
    .replace(/\s+/g, "-")
    .toLowerCase();

mkdirSync("fotos/out", { recursive: true });

for (const [path, name, account] of PAGES) {
  test(`foto ${name}`, async ({ page }) => {
    await page.emulateMedia({ reducedMotion: "reduce" });
    await mockSession(page, { loggedIn: account !== false, admin: account === "admin" });
    const missing = await mockApi(page);
    const report: Record<string, string[]> = {};
    for (const [width, height] of SIZES) {
      await page.setViewportSize({ width, height });
      await page.goto(path);
      await expectLoaded(page, missing).catch((error: Error) => {
        report[`${width}-carregou`] = [error.message.slice(0, 400)];
      });
      await page.evaluate(() => document.fonts.ready);
      report[width] = await layoutProblems(page);
      await page.screenshot({
        path: `fotos/out/${slug(name)}-${width}.jpg`,
        fullPage: true,
        quality: 70,
      });
    }
    writeFileSync(`fotos/out/${slug(name)}.json`, JSON.stringify(report, null, 1));
  });
}

for (const state of STATES) {
  test(`foto ${state.name}`, async ({ page }) => {
    await page.emulateMedia({ reducedMotion: "reduce" });
    await mockSession(page, { loggedIn: true });
    const missing = await mockApi(page, 0, state.overrides);
    const report: Record<string, string[]> = {};
    for (const [width, height] of SIZES) {
      await page.setViewportSize({ width, height });
      await page.goto(state.path);
      await expectLoaded(page, missing).catch((error: Error) => {
        report[`${width}-carregou`] = [error.message.slice(0, 400)];
      });
      await state.open(page).catch((error: Error) => {
        report[`${width}-erro`] = [error.message.slice(0, 300)];
      });
      await page.evaluate(() => document.fonts.ready);
      report[width] = await layoutProblems(page);
      report[`${width}-largos`] = await page.evaluate(() =>
        [...document.querySelectorAll("main *")]
          .filter((element) => element.getBoundingClientRect().right > innerWidth + 1)
          .slice(0, 25)
          .map((element) => {
            const style = getComputedStyle(element);
            const box = element.getBoundingClientRect();
            return `${element.tagName}.${String(element.className).split(" ")[0]} x=${Math.round(box.left)} w=${Math.round(box.width)} d=${style.display} ws=${style.whiteSpace} mw=${style.minWidth} gtc=${style.gridTemplateColumns} flex=${style.flex}`;
          }),
      );
      await page.screenshot({
        path: `fotos/out/estado-${slug(state.name)}-${width}.jpg`,
        quality: 70,
      });
    }
    writeFileSync(`fotos/out/estado-${slug(state.name)}.json`, JSON.stringify(report, null, 1));
  });
}
