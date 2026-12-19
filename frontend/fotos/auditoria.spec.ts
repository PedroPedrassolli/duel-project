import { readFileSync, writeFileSync } from "node:fs";
import AxeBuilder from "@axe-core/playwright";
import { test, type Page } from "@playwright/test";

const TYPES: Record<string, string> = { html: "text/html", css: "text/css", js: "text/javascript", svg: "image/svg+xml", png: "image/png" };
const FONTS: Record<string, string> = {
  "marcellus.woff2": "fotos/propostas/fontes/marcellus.woff2",
  "sora.woff2": "fotos/propostas/fontes/sora.woff2",
  "hanken.woff2": "node_modules/@fontsource-variable/hanken-grotesk/files/hanken-grotesk-latin-wght-normal.woff2",
};
async function serve(page: Page) {
  if (process.env.CARTA_FALSA) {
    const fake = readFileSync(process.env.CARTA_FALSA);
    await page.route("https://gx-project-imagens.pages.dev/**", (route) => route.fulfill({ body: fake, contentType: "image/png" }));
  }
  await page.route("https://propostas.gx/**", (route) => {
    const path = new URL(route.request().url()).pathname.slice(1);
    if (path.startsWith("fontes/")) return route.fulfill({ body: readFileSync(FONTS[path.slice(7)] ?? ""), contentType: "font/woff2" });
    return route.fulfill({ body: readFileSync(`fotos/propostas/${path}`), contentType: TYPES[path.split(".").pop() ?? ""] ?? "text/plain" });
  });
}
const NAMES = ["inicio","personagens","modal","jogar","salas","decks","deck","colecao","cartas","loja","pacote","desafios","perfil","entrar","verso","avatar"];
NAMES.push(...["duelo?s=comeco", "duelo?s=principal", "duelo?s=tributo", "duelo?s=posicao", "duelo?s=ataque", "duelo?s=corrente", "duelo?s=dano", "duelo?s=escolher", "duelo?s=oponente", "duelo?s=pilha", "duelo?s=moeda", "duelo?s=declarar", "duelo?s=detalhe", "duelo?s=mais", "duelo?s=conexao", "duelo?s=fim", "duelo?s=elos", "duelo?s=equipar", "duelo?s=continua", "duelo?s=controle", "duelo?s=fichas", "duelo?s=virar", "duelo?s=ritual", "duelo?s=descartar", "duelo?s=revelar", "duelo?s=ordem", "duelo?s=gatilho", "duelo?s=fusao", "duelo?s=derrota"]);
const report: Record<string, unknown> = {};
for (const name of NAMES) {
  test(`auditoria ${name}`, async ({ page }) => {
    await serve(page);
    for (const [device, width, height] of [["celular", 390, 844], ["computador", 1440, 900]] as const) {
      await page.setViewportSize({ width, height });
      await page.goto(`https://propostas.gx/${name.includes("?") ? name.replace("?", ".html?") : name + ".html"}`);
      await page.waitForLoadState("networkidle");
      await page.evaluate(() => document.fonts.ready);
      const axe = await new AxeBuilder({ page }).withTags(["wcag2a", "wcag2aa", "wcag21aa", "wcag22aa"]).disableRules(["region", "landmark-one-main", "page-has-heading-one", "html-has-lang", "document-title", "label", "image-alt", "link-name", "select-name"]).analyze();
      const own = await page.evaluate((mobile) => {
        const found: string[] = [];
        const vis = (el: Element) => { const r = el.getBoundingClientRect(); const s = getComputedStyle(el); return r.width > 0 && r.height > 0 && s.visibility !== "hidden" && s.display !== "none"; };
        for (const el of document.querySelectorAll("a, button, .btn, input, select, label.opt, .opt, .seg a, .chips a, .tabs a, .groups a")) {
          if (!vis(el)) continue;
          const r = el.getBoundingClientRect();
          const min = mobile ? 44 : 32;
          if ((r.height < min || r.width < min) && (el.textContent ?? "").trim()) found.push(`toque pequeno ${Math.round(r.width)}x${Math.round(r.height)}: ${(el.textContent ?? "").trim().slice(0, 30)}`);
        }
        const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
        const small = new Set<string>();
        while (walker.nextNode()) {
          const n = walker.currentNode; const t = (n.textContent ?? "").trim(); if (!t) continue;
          const el = n.parentElement!; if (!vis(el) || el.closest("[aria-hidden=true]")) continue;
          const fs = parseFloat(getComputedStyle(el).fontSize);
          if (fs < 12) small.add(`${fs}px: ${t.slice(0, 24)}`);
        }
        found.push(...[...small].map((x) => `letra pequena ${x}`));
        if (document.documentElement.scrollWidth > innerWidth + 1) found.push(`rola para o lado: ${document.documentElement.scrollWidth}`);
        return found;
      }, device === "celular");
      report[`${name}-${device}`] = {
        axe: axe.violations.map((v) => `${v.id} (${v.nodes.length}): ${v.nodes.slice(0, 3).map((n) => n.target.join(" ")).join(" | ")}`),
        proprio: own,
      };
    }
    writeFileSync(`fotos/out/auditoria-${name.replace("?s=", "-")}.json`, JSON.stringify(report, null, 1));
  });
}
