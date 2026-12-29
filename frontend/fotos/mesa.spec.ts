import { mkdirSync } from "node:fs";
import { test } from "@playwright/test";
import { mockSession } from "../e2e/support.ts";
import { mockApi } from "../e2e/layoutMocks.ts";
import { layoutProblems } from "../e2e/layoutCheck.ts";
import { CARDS, LINK_MATCH, SEM_LINK } from "./mesa.ts";

const OUT = process.env.OUT ?? "/tmp/fotos";
mkdirSync(OUT, { recursive: true });
const SIZES = [[320, 568], [360, 640], [390, 844], [412, 915], [768, 1024], [844, 390], [1024, 768], [1280, 800], [1440, 900], [1920, 1080]] as const;
for (const [name, match] of [["hoje", SEM_LINK], ["link", LINK_MATCH]] as const)
  for (const [width, height] of SIZES)
    test(`${name} ${width}x${height}`, async ({ page }) => {
      await page.setViewportSize({ width, height });
      await page.emulateMedia({ reducedMotion: "reduce" });
      await mockSession(page, { loggedIn: true });
      await mockApi(page, 0, { "/api/matches/5": match, "/api/cards": CARDS });
      await page.goto("/duelo/5");
      await page.locator(".board").waitFor();
      await page.waitForTimeout(700);
      const info = await page.evaluate(() => {
        const box = (s: string) => document.querySelector(s)?.getBoundingClientRect();
        const board = document.querySelector(".board")!;
        const kids = [...board.children].map((k) => k.getBoundingClientRect()).filter((b) => b.height > 0);
        return {
          zona: Math.round(document.querySelector<HTMLElement>(".monster-row .zone")?.offsetWidth ?? 0),
          mesa: Math.round(box(".board")?.height ?? 0),
          usado: Math.round(kids.reduce((t, b) => t + b.height, 0)),
          vaza: board.scrollHeight - board.clientHeight,
          linha: Math.round(box(".extra-row, .phase-row")?.height ?? 0),
        };
      });
      console.log(`${name} ${width}x${height} ${JSON.stringify(info)} ${JSON.stringify(await layoutProblems(page))}`);
      await page.screenshot({ path: `${OUT}/${name}-${width}.png` });
    });
