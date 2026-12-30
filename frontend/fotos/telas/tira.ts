import { mkdirSync, readFileSync, writeFileSync, existsSync } from "node:fs";
import { chromium, type Browser, type Page } from "@playwright/test";
import { layoutProblems } from "../../e2e/layoutCheck.ts";
import { cardImages, missing } from "./imagens.ts";
import { SCREENS, type Screen } from "./telas.ts";

const BASE = process.env.BASE ?? "http://localhost:4174";
const OUT = process.env.OUT ?? "/tmp/fotos";
const LIVE = process.env.AO_VIVO === "1";
const RECORD = process.env.GRAVAR === "1";
const [only = "", sizesArg = "390x844,1280x800"] = process.argv.slice(2);
const sizes = sizesArg.split(",").map((size) => size.split("x").map(Number) as [number, number]);
mkdirSync(OUT, { recursive: true });
const SESSIONS = process.env.SESSOES ?? "/tmp/sessoes";
if (LIVE) mkdirSync(SESSIONS, { recursive: true });

async function session(browser: Browser, user: string) {
  const file = `${SESSIONS}/${user}.json`;
  if (existsSync(file)) return file;
  const context = await browser.newContext({ baseURL: BASE, locale: "pt-BR" });
  const page = await context.newPage();
  await cardImages(page);
  await page.goto("/entrar");
  await page.getByLabel("E-mail").fill(`${user}@example.com`);
  await page.getByLabel("Senha", { exact: true }).fill("duelista123");
  await page.getByRole("main").getByRole("button", { name: "Entrar" }).click();
  await page.getByRole("navigation", { name: "Principal" }).waitFor();
  await page.waitForURL((url) => !url.pathname.startsWith("/entrar"));
  await context.storageState({ path: file });
  await context.close();
  return file;
}

async function shoot(browser: Browser, screen: Screen, [width, height]: [number, number]) {
  const user = screen.user ?? "lab";
  const context = await browser.newContext({
    baseURL: BASE,
    locale: "pt-BR",
    viewport: {
      width,
      height: screen.tall && width < 500 ? Math.max(height, screen.tall) : height,
    },
    reducedMotion: "reduce",
    deviceScaleFactor: Number(process.env.ESCALA ?? 1),
    ...(LIVE && user && { storageState: await session(browser, user) }),
  });
  const page = await context.newPage();
  await cardImages(page);
  page.setDefaultTimeout(8000);
  await answers(page, screen);
  const errors: string[] = [];
  page.on("pageerror", (error) => errors.push(error.message.slice(0, 200)));
  await page.goto(screen.path);
  await page.waitForLoadState("networkidle");
  let failed = "";
  try {
    await screen.open?.(page);
  } catch (error) {
    failed = String(error).slice(0, 400);
  }
  await page.waitForTimeout(screen.wait ?? 350);
  const name = `${screen.name}-${width}`;
  await page.screenshot({ path: `${OUT}/${name}.jpg`, quality: 85, type: "jpeg" });
  const problems = await layoutProblems(page);
  console.log(`${name} ${JSON.stringify(problems)} ${errors.join(" | ")} ${failed}`);
  await page.unrouteAll({ behavior: "ignoreErrors" });
  await context.close();
}

async function answers(page: Page, screen: Screen) {
  const user = screen.user ?? "lab";
  await page.route(/\/(api|up)\//, async (route) => {
    const request = route.request();
    const url = new URL(request.url());
    const file = new URL(`./dados/${recordName(user, url, request.method())}`, import.meta.url);
    if (LIVE) {
      if (!RECORD) return route.continue();
      const response = await route.fetch();
      const body = await response.text();
      if (response.ok() && url.pathname !== "/api/cards") writeFileSync(file, body);
      return route.fulfill({ response, body });
    }
    const saved =
      url.pathname === "/api/cards" ? new URL("./dados/cards.json", import.meta.url) : file;
    if (existsSync(saved))
      return route.fulfill({ contentType: "application/json", body: readFileSync(saved) });
    if (request.method() === "GET") console.log(`sem dado: ${url.pathname}${url.search}`);
    return route.fulfill({ status: 404, json: { error: { message: "sem dado" } } });
  });
  for (const [path, body] of Object.entries(screen.answers ?? {}))
    await page.route(
      (url) => url.pathname === path,
      (route) => route.fulfill({ json: { data: body } }),
    );
  for (const [path, change] of Object.entries(screen.patch ?? {}))
    await page.route(
      (url) => url.pathname === path,
      async (route) => {
        const file = new URL(
          `./dados/${recordName(user, new URL(route.request().url()))}`,
          import.meta.url,
        );
        const text = LIVE ? await (await route.fetch()).text() : readFileSync(file, "utf8");
        if (LIVE && RECORD) writeFileSync(file, text);
        const body = JSON.parse(text) as { data: unknown };
        await route.fulfill({ json: { ...body, data: change(body.data) } });
      },
    );
  let step = 0;
  await page.route("**/api/matches/*/responses", (route) => {
    const body = screen.replies?.[step++] as Record<string, unknown> | undefined;
    return route.fulfill({ json: { data: body && { ...body, seq: 1000 + step } } });
  });
}

const recordName = (user: string, url: URL, method = "GET") =>
  `${user || "fora"}-${method === "GET" ? "" : method}${(url.pathname + url.search).replace(/[^a-z0-9]+/gi, "_")}.json`;

const browser = await chromium.launch(
  process.env.LOCAL === "1" ? { executablePath: "/tmp/chromium", args: ["--no-sandbox"] } : {},
);
if (LIVE) for (const user of ["lab", "novo"]) await session(browser, user);
const wanted = SCREENS.filter((screen) =>
  only.split(",").some((name) => screen.name.startsWith(name)),
);
const jobs = wanted.flatMap((screen) =>
  (screen.sizes ?? sizes).map((size) => [screen, size] as const),
);
await Promise.all(
  Array.from({ length: 4 }, async () => {
    for (let job = jobs.shift(); job; job = jobs.shift()) await shoot(browser, ...job);
  }),
);
await browser.close();
if (RECORD) {
  const file = new URL("./dados/codigos.txt", import.meta.url);
  const known = existsSync(file) ? readFileSync(file, "utf8").split("\n").map(Number) : [];
  const codes = new Set([...known, ...missing]);
  writeFileSync(file, `${[...codes].filter((code) => code > 0).join("\n")}\n`);
}
