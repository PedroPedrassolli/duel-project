import { mkdirSync, writeFileSync } from "node:fs";
import { test } from "@playwright/test";
import { prepare } from "./dados.ts";

mkdirSync("fotos/out", { recursive: true });
const median = (list: number[]) => [...list].sort((a, b) => a - b)[Math.floor(list.length / 2)];

test("tempo de abrir a coleção", async ({ browser }) => {
  const times: number[] = [];
  let nodes = 0;
  for (let run = 0; run < 9; run += 1) {
    const page = await browser.newPage({ viewport: { width: 390, height: 844 } });
    await prepare(page, "grande");
    const cdp = await page.context().newCDPSession(page);
    await cdp.send("Emulation.setCPUThrottlingRate", { rate: 4 });
    await page.addInitScript(() => {
      const look = () => {
        if (document.querySelector(".card-grid li")) Object.assign(window, { ready: performance.now() });
        else requestAnimationFrame(look);
      };
      look();
    });
    await page.goto("/colecao");
    await page.waitForFunction(() => "ready" in window);
    times.push(await page.evaluate(() => (window as unknown as { ready: number }).ready));
    nodes = await page.evaluate(() => document.querySelectorAll("*").length);
    await page.close();
  }
  writeFileSync(
    `fotos/out/tempo-${process.env.FOTO}.json`,
    JSON.stringify({ mediana: median(times), times, nodes, found: [] }),
  );
});
