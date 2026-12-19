import { expect, test } from "@playwright/test";
import { mockSession } from "./support.ts";

test.beforeEach(async ({ page }) => mockSession(page));

test("o tema usa o roxo e azul da Arena e as fontes Marcellus SC e Sora", async ({ page }) => {
  await page.goto("/");
  await page.evaluate(() => document.fonts.ready);
  const theme = await page.evaluate(() => {
    const root = getComputedStyle(document.documentElement);
    const fonts = [...document.fonts].map((font) => font.family.replaceAll('"', ""));
    return {
      bg: root.getPropertyValue("--color-bg").trim(),
      primary: root.getPropertyValue("--color-primary").trim(),
      fonts: [...new Set(fonts)].sort(),
    };
  });
  expect(theme.bg).toBe("#05060f");
  expect(theme.primary).toBe("#7262e2");
  expect(theme.fonts).toEqual(
    expect.arrayContaining(["Hanken Grotesk Variable", "Marcellus SC", "Sora Variable"]),
  );
  expect(theme.fonts).not.toEqual(expect.arrayContaining(["Cinzel Variable"]));
  const cta = page.locator(".cta:not(.secondary)").first();
  await expect(cta).toBeVisible();
  expect(await cta.evaluate((link) => getComputedStyle(link).backgroundImage)).toContain(
    "rgb(114, 98, 226)",
  );
  await expect(cta).not.toHaveCSS("background-color", "rgb(242, 196, 90)");
});
