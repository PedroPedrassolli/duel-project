import { mkdirSync } from "node:fs";
import { test, type Page } from "@playwright/test";
import { layoutProblems } from "../../e2e/layoutCheck.ts";
import { signIn } from "../../e2e-full/support.ts";

type Foto = [string, string, ((page: Page) => Promise<unknown>)?, boolean?];
const tab = (page: Page) => page.getByRole("dialog").getByRole("button", { name: /^VRAINS/ }).click();
const press = (name: string | RegExp) => (page: Page) => page.getByRole("button", { name }).first().click();

const MESTRE: Foto[] = [
  ["inicio", "/"],
  ["jogar", "/jogar"],
  ["rivais-1", "/personagens?epoca=vrains", undefined, true],
  ["rivais-2", "/personagens?epoca=vrains", press(/^Ignis/), true],
  ["rival-aberto", "/personagens?epoca=vrains", press(/^Duelar/)],
  ["avatar", "/perfil", async (page) => { await press("Trocar avatar")(page); await tab(page); }],
  ["perfil", "/perfil", undefined, true],
  ["loja", "/loja?epoca=vrains", undefined, true],
  ["chances", "/loja?epoca=vrains", (page) => page.getByText("Ver as chances").first().click()],
  ["por-pacote", "/colecao/pacotes?epoca=vrains&ordem=jogo", undefined, true],
  ["colecao", "/colecao?epoca=vrains"],
  ["desafios", "/desafios", async (page) => { await press(/^VRAINS/)(page); }, true],
  ["decks", "/decks"],
  ["deck-vrains", "/decks", async (page) => { await page.getByRole("listitem").filter({ hasText: "Ciclone de Dados" }).getByRole("link", { name: "Editar" }).click(); await page.waitForLoadState("networkidle"); }],
  ["verso", "/decks", async (page) => { await page.getByRole("listitem").filter({ hasText: "Ciclone de Dados" }).getByRole("link", { name: "Editar" }).click(); await press(/Verso/)(page); await tab(page); }],
  ["copiar", "/decks", async (page) => { await press("Copiar deck de personagem")(page); await tab(page); }],
  ["conversor", "/loja/conversor"],
  ["salas", "/salas"],
  ["pacote-aberto", "/loja?epoca=vrains", async (page) => { await press(/^Comprar 10/)(page); await page.waitForTimeout(1500); await page.getByRole("button", { name: /Virar todas|Ver tudo|Pular/ }).first().click({ timeout: 8000 }).catch(() => {}); await page.waitForTimeout(1500); }],
];
const NOVO: Foto[] = [
  ["novo-rivais", "/personagens?epoca=vrains", undefined, true],
  ["novo-loja", "/loja?epoca=vrains"],
  ["novo-copiar", "/decks", async (page) => { await press("Copiar deck de personagem")(page); await tab(page); }],
  ["novo-avatar", "/perfil", async (page) => { await press("Trocar avatar")(page); await tab(page); }],
  ["novo-deck-inicial", "/personagens?epoca=vrains", press(/Receber/)],
];
const CARD = `<svg xmlns="http://www.w3.org/2000/svg" width="268" height="391" viewBox="0 0 268 391"><rect width="268" height="391" fill="#1f4f86"/><rect x="28" y="70" width="212" height="210" fill="#88b7e8"/><circle cx="134" cy="150" r="50" fill="#f3d9a4"/></svg>`;
const SIZES = [[390, 844], [1280, 800]] as const;
const ALL = [[320, 640], [360, 780], [412, 915], [768, 1024], [1024, 768], [1440, 900], [1920, 1080]] as const;
const out = process.env["SAIDA"] ?? "fotos/out";
mkdirSync(out, { recursive: true });

for (const [email, fotos] of [["mestre@example.com", MESTRE], ["crowler@example.com", NOVO]] as const)
  for (const [width, height] of SIZES)
    for (const [name, path, open, whole] of fotos)
      test(`${name} ${width}`, async ({ page }) => {
        const bad: string[] = [];
        page.on("response", (response) => response.status() >= 400 && bad.push(`${response.status()} ${response.url()}`));
        page.on("pageerror", (error) => bad.push(error.message));
        await page.emulateMedia({ reducedMotion: "reduce" });
        if (process.env["CHROMIUM"]) await page.route("**/*.webp*", (route) => route.fulfill({ contentType: "image/svg+xml", body: CARD }));
        await page.setViewportSize({ width, height });
        await signIn(page, email.replace("crowler", `novo${width}`));
        await page.goto(path);
        await page.waitForLoadState("networkidle");
        if (open) await open(page);
        await page.waitForLoadState("networkidle");
        if (whole) {
          await page.addStyleTag({ content: "*{content-visibility:visible!important}" });
          await page.evaluate(async () => {
            for (let y = 0; y < document.body.scrollHeight; y += 500) {
              scrollTo(0, y);
              await new Promise((resolve) => setTimeout(resolve, 120));
            }
            scrollTo(0, 0);
          });
          await page.waitForLoadState("networkidle");
        }
        await page.waitForTimeout(700);
        await page.screenshot({ path: `${out}/${width}-${name}.jpg`, type: "jpeg", quality: 80, fullPage: Boolean(whole) });
        const broken = await page.evaluate(() => [...document.images].filter((image) => image.complete && !image.naturalWidth).map((image) => image.src));
        const problems: string[] = [];
        for (const [w, h] of width === 390 ? [[width, height] as const, ...ALL] : [[width, height] as const]) {
          await page.setViewportSize({ width: w, height: h });
          await page.waitForTimeout(150);
          problems.push(...(await layoutProblems(page)).map((problem) => `${w}: ${problem}`));
        }
        console.log(`#${name} ${width}`, JSON.stringify({ problems, bad: [...new Set(bad)].slice(0, 5), broken: broken.length ? broken.slice(0, 5) : 0 }));
      });
