import { test, type Page } from "@playwright/test";
import { appendFileSync, mkdirSync } from "node:fs";
import { ERA_STATES } from "../e2e/eraMocks.ts";
import { mockApi } from "../e2e/layoutMocks.ts";
import { mockSession } from "../e2e/support.ts";

const AGENT = "duel-project-imagens/1.0 (https://github.com/PedroPedrassolli/duel-project)";
const SIZES = [
  [320, 568],
  [390, 844],
  [844, 390],
  [1280, 800],
  [1920, 1080],
] as const;

mkdirSync("fotos/out", { recursive: true });

async function download(url: string) {
  const code = /(\d+)\.webp/.exec(url)?.[1];
  const places = [url, code && `https://images.ygoprodeck.com/images/cards/${code}.jpg`];
  for (const place of places) {
    if (!place) continue;
    const found = await fetch(place, { headers: { "User-Agent": AGENT } }).catch(() => null);
    if (found?.ok && found.headers.get("content-type")?.startsWith("image/"))
      return { body: Buffer.from(await found.arrayBuffer()), type: found.headers.get("content-type")! };
  }
  appendFileSync("fotos/out/falhas.txt", `${url}\n`);
  return null;
}

const saved = new Map<string, ReturnType<typeof download>>();

async function realImages(page: Page) {
  await page.route(/pages\.dev/, async (route) => {
    const url = route.request().url();
    if (!saved.has(url)) saved.set(url, download(url));
    const image = await saved.get(url);
    return image
      ? route.fulfill({ body: image.body, contentType: image.type })
      : route.fulfill({ status: 404, body: "" });
  });
}

ERA_STATES.filter((state) => /Link/.test(state.name) && /duel/i.test(state.path)).forEach(
  (state, index) => {
    for (const [width, height] of SIZES)
      test(`${state.name} ${width}x${height}`, async ({ page }) => {
        await page.setViewportSize({ width, height });
        await mockSession(page, { loggedIn: true });
        await mockApi(page, 0, state.overrides ?? {});
        await realImages(page);
        await page.goto(state.path);
        await state.open(page);
        await page.waitForLoadState("networkidle");
        await page.waitForTimeout(600);
        const number = String(index).padStart(2, "0");
        await page.screenshot({ path: `fotos/out/${number}-${width}.png` });
      });
  },
);
