import { mkdirSync, writeFileSync } from "node:fs";
import { test } from "@playwright/test";
import { prepare } from "./dados.ts";

mkdirSync("fotos/out", { recursive: true });
const median = (list: number[]) => Math.round([...list].sort((a, b) => a - b)[Math.floor(list.length / 2)] ?? 0);

test("tempo de abrir a coleção, antes e depois em voltas alternadas", async ({ browser }) => {
  const times: Record<string, number[]> = { "4173": [], "4174": [] };
  for (let run = 0; run < 42; run += 1) {
    const port = run % 2 ? "4174" : "4173";
    const page = await browser.newPage({ viewport: { width: 390, height: 844 }, locale: "pt-BR" });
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
    await page.goto(`http://localhost:${port}/colecao`);
    await page.waitForFunction(() => "ready" in window);
    if (run > 1)
      times[port]?.push(await page.evaluate(() => (window as unknown as { ready: number }).ready));
    await page.close();
  }
  writeFileSync(
    "fotos/out/tempo.json",
    JSON.stringify({ depois: median(times["4173"] ?? []), antes: median(times["4174"] ?? []), times, found: [] }),
  );
});
