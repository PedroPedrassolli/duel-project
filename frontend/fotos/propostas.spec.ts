import { readFileSync } from "node:fs";
import { test, type Page } from "@playwright/test";

const FONTS: Record<string, string> = {
  "marcellus.woff2": "fotos/propostas/fontes/marcellus.woff2",
  "sora.woff2": "fotos/propostas/fontes/sora.woff2",
  "hanken.woff2":
    "node_modules/@fontsource-variable/hanken-grotesk/files/hanken-grotesk-latin-wght-normal.woff2",
};
const TYPES: Record<string, string> = {
  html: "text/html",
  css: "text/css",
  js: "text/javascript",
  svg: "image/svg+xml",
  png: "image/png",
};

async function serve(page: Page) {
  if (process.env.CARTA_FALSA) {
    const fake = readFileSync(process.env.CARTA_FALSA);
    await page.route("https://gx-project-imagens.pages.dev/**", (route) =>
      route.fulfill({ body: fake, contentType: "image/png" }),
    );
  }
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

const NAMES = [
  "inicio",
  "personagens",
  "modal",
  "jogar",
  "salas",
  "decks",
  "deck",
  "colecao",
  "cartas",
  "loja",
  "pacote",
  "desafios",
  "perfil",
  "entrar",
  "verso",
  "avatar",
];
const DUEL = ["duelo?s=comeco", "duelo?s=principal", "duelo?s=tributo", "duelo?s=posicao", "duelo?s=ataque", "duelo?s=corrente", "duelo?s=dano", "duelo?s=escolher", "duelo?s=oponente", "duelo?s=pilha", "duelo?s=moeda", "duelo?s=declarar", "duelo?s=detalhe", "duelo?s=mais", "duelo?s=conexao", "duelo?s=fim", "duelo?s=elos", "duelo?s=equipar", "duelo?s=continua", "duelo?s=controle", "duelo?s=fichas", "duelo?s=virar", "duelo?s=ritual", "duelo?s=descartar", "duelo?s=revelar", "duelo?s=ordem", "duelo?s=gatilho", "duelo?s=fusao", "duelo?s=derrota"];
NAMES.push(...DUEL);
const FULL_SCREEN = ["modal", ...DUEL];
const url = (name: string) => (name.includes("?") ? name.replace("?", ".html?") : `${name}.html`);
const file = (name: string) => name.replace("?s=", "-");

for (const name of NAMES) {
  test(`proposta ${name}`, async ({ page }) => {
    await serve(page);
    for (const [device, width, height] of SIZES) {
      await page.setViewportSize({ width, height });
      await page.goto(`https://propostas.gx/${url(name)}`);
      await page.waitForLoadState("networkidle");
      await page.evaluate(() => document.fonts.ready);
      await page.waitForTimeout(400);
      await page.screenshot({
        path: `fotos/out/proposta-${file(name)}-${device}.png`,
        fullPage: !FULL_SCREEN.includes(name),
      });
    }
  });
}
