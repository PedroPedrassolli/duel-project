import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { expect, test, type Page } from "@playwright/test";
import { expectAccessible, mockSession } from "../e2e/support.ts";
import { layoutProblems } from "../e2e/layoutCheck.ts";
import { mockApi } from "../e2e/layoutMocks.ts";
import type { Lesson, LessonStep } from "../src/lessons/api.ts";
import type { Place } from "../src/duel/api.ts";
import { commands } from "../src/duel/commands.ts";

const LESSONS = JSON.parse(
  readFileSync(new URL("licoes.json", import.meta.url), "utf8"),
) as (Lesson & { summary: string })[];
const OUT = "fotos/out";
mkdirSync(OUT, { recursive: true });

async function open(page: Page, path: string, { loggedIn = true, done = 0 } = {}) {
  await page.addInitScript(() => localStorage.setItem("gx-animacoes-do-duelo", "off"));
  await page.emulateMedia({ reducedMotion: "reduce" });
  await mockSession(page, { loggedIn, new_eras: true });
  await mockApi(page);
  await page.route("**/api/lessons", (route) =>
    route.fulfill({
      json: {
        data: LESSONS.map(({ id, trail, name, summary }, index) => ({
          id,
          trail,
          name,
          summary,
          done: index < done,
        })),
      },
    }),
  );
  await page.route("**/api/lessons/*", (route) => {
    const id = route.request().url().split("/").at(-1);
    return route.fulfill({ json: { data: LESSONS.find((lesson) => lesson.id === id) } });
  });
  await page.goto(path);
}

const settle = (page: Page) => page.evaluate(() => document.fonts.ready);

async function shot(page: Page, name: string, fullPage = false) {
  await settle(page);
  await page.waitForLoadState("networkidle");
  await page.waitForTimeout(300);
  const found = await layoutProblems(page).catch((error: Error) => [String(error)]);
  if (fullPage) {
    const width = page.viewportSize()?.width ?? 0;
    const height = await page.evaluate(() => document.documentElement.scrollHeight);
    await page.setViewportSize({ width, height });
    await page.waitForLoadState("networkidle");
    await page.waitForTimeout(400);
  }
  await page.screenshot({ path: `${OUT}/${name}.jpg`, quality: 88 });
  writeFileSync(`${OUT}/${name}.json`, JSON.stringify(found));
}

const press = (page: Page, name: string | RegExp) =>
  page.locator("dialog[open]").getByRole("button", { name }).first().click();

const PHASES: Record<string, RegExp> = {
  battle: /^(Ir para a Batalha|Batalha)$/,
  main2: /^(Ir para a Principal 2|Principal 2)$/,
  end: /^(Encerrar o turno|Encerrar)$/,
};

const LISTS: Record<string, string> = {
  summon: "summonable",
  spsummon: "spsummonable",
  mset: "msetable",
  sset: "ssetable",
  activate: "activatable",
  attack: "attackable",
};

async function openCard(page: Page, step: LessonStep) {
  const command = String(step.answer.command);
  const card = (step.state.view.prompt?.[LISTS[command] ?? ""] as Place[])[
    Number(step.answer.index)
  ];
  if (!card) throw new Error("a carta do passo não está na pergunta");
  if (card.location === 0x40) {
    const extra = page
      .locator(".side:not(.opponent)")
      .getByRole("button", { name: /^(Seu )?Extra/ })
      .filter({ visible: true })
      .first();
    await extra.click();
    await page
      .locator("dialog[open] li[data-actionable] button, dialog[open] [data-actionable] button")
      .first()
      .click();
  } else {
    await page
      .locator(".side:not(.opponent) [data-actionable] button")
      .filter({ visible: true })
      .first()
      .click();
  }
}

async function play(page: Page, step: LessonStep) {
  const { answer } = step;
  const prompt = step.state.view.prompt;
  const command = String(answer.command ?? "");
  if (PHASES[command])
    return page
      .getByRole("button", { name: PHASES[command] })
      .filter({ visible: true })
      .first()
      .click();
  if (command) {
    if (step.alone) await page.getByRole("button", { name: "Mostrar onde" }).click();
    await openCard(page, step);
    const all = commands(prompt);
    const wanted = all.find((item) => item.command === command && item.index === answer.index);
    return page
      .locator("dialog[open] .actions")
      .getByRole("button", { name: new RegExp(`^${wanted?.verb}`) })
      .first()
      .click();
  }
  if (prompt?.type === "select_position")
    return press(page, answer.position === 1 ? /^Ataque/ : /^Defesa/);
  if (prompt?.type === "select_effectyn") return press(page, answer.yes ? "Sim, usar" : "Não usar");
  if (prompt?.type === "select_chain") {
    return Number(answer.index) < 0 ? press(page, /^Não/) : press(page, /^(Ativar|Encadear)/);
  }
  if (Number(answer.index) < 0) return press(page, "Concluir");
  const picks = (answer.indexes as number[] | undefined) ?? [Number(answer.index)];
  for (const index of picks) await page.locator("dialog[open] .picks label").nth(index).click();
  return press(page, "Confirmar");
}

const SIZES = [
  ["celular", 360, 740],
  ["computador", 1280, 800],
] as const;

for (const lesson of LESSONS) {
  for (const [device, width, height] of SIZES) {
    test(`joga ${lesson.id} no ${device}`, async ({ page }) => {
      const report = {
        done: 0,
        steps: lesson.steps.length,
        problems: {} as Record<string, string[]>,
        boards: [] as number[],
        error: "",
      };
      const errors: string[] = [];
      page.on("pageerror", (error) => errors.push(String(error)));
      try {
        await page.setViewportSize({ width, height });
        await open(page, `/aprender/${lesson.id}`);
        for (const [index, step] of lesson.steps.entries()) {
          await expect(page.locator(".lesson-count")).toHaveText(
            `Passo ${index + 1} de ${lesson.steps.length}`,
          );
          await settle(page);
          report.boards.push(Math.round((await page.locator(".board").boundingBox())?.height ?? 0));
          const found = await layoutProblems(page);
          if (found.length > 0) report.problems[index + 1] = found;
          await play(page, step);
          report.done = index + 1;
        }
        await expect(page.getByRole("dialog", { name: "Lição concluída" })).toBeVisible();
        const found = await layoutProblems(page);
        if (found.length > 0) report.problems.fim = found;
      } catch (error) {
        report.error = String(error).slice(0, 600);
        await page.screenshot({ path: `${OUT}/falha-${lesson.id}-${device}.jpg`, quality: 70 });
      }
      writeFileSync(
        `${OUT}/joga-${lesson.id}-${device}.json`,
        JSON.stringify({ ...report, errors }),
      );
    });
  }
}

const WIDTHS = [
  [320, 640],
  [360, 740],
  [390, 844],
  [412, 915],
  [768, 1024],
  [1024, 768],
  [1280, 800],
  [1440, 900],
  [1920, 1080],
] as const;

const playUntil = async (page: Page, id: string, count: number) => {
  const steps = LESSONS.find((lesson) => lesson.id === id)?.steps.slice(0, count) ?? [];
  for (const step of steps) await play(page, step);
};

const SCREENS: {
  name: string;
  path: string;
  loggedIn?: boolean;
  done?: number;
  full?: boolean;
  reach?: (page: Page) => Promise<void>;
}[] = [
  { name: "lista", path: "/aprender", done: 3, full: true },
  { name: "jogar", path: "/jogar", full: true },
  { name: "passo", path: "/aprender/sincro" },
  {
    name: "acoes",
    path: "/aprender/sincro",
    reach: (page) => openCard(page, LESSONS.find((lesson) => lesson.id === "sincro")!.steps[0]!),
  },
  { name: "extra", path: "/aprender/sincro", reach: (page) => playUntil(page, "sincro", 3) },
  { name: "escolha", path: "/aprender/sincro", reach: (page) => playUntil(page, "sincro", 2) },
  { name: "xyz", path: "/aprender/xyz", reach: (page) => playUntil(page, "xyz", 8) },
  { name: "pendulo", path: "/aprender/pendulo", reach: (page) => playUntil(page, "pendulo", 2) },
  {
    name: "errou",
    path: "/aprender/invocar-e-atacar",
    reach: async (page) => {
      await playUntil(page, "invocar-e-atacar", 1);
      const more = page.getByRole("button", { name: "Mais", exact: true });
      if (await more.isVisible()) await more.click();
      await page
        .getByRole("button", { name: "Encerrar o turno" })
        .filter({ visible: true })
        .first()
        .click();
    },
  },
  {
    name: "sozinho",
    path: "/aprender/magias-e-armadilhas",
    reach: (page) => playUntil(page, "magias-e-armadilhas", 8),
  },
  {
    name: "fim",
    path: "/aprender/sincro",
    done: 7,
    reach: (page) => playUntil(page, "sincro", 99),
  },
  {
    name: "fim-visitante",
    path: "/aprender/invocar-e-atacar",
    loggedIn: false,
    reach: (page) => playUntil(page, "invocar-e-atacar", 99),
  },
];

for (const screen of SCREENS) {
  test(`foto ${screen.name}`, async ({ page }) => {
    for (const [width, height] of WIDTHS) {
      await page.setViewportSize({ width, height });
      await open(page, screen.path, screen);
      await expect(
        page.locator(".lesson-count, .lesson-trails, .play-doors").first(),
      ).toBeVisible();
      const failed = await screen.reach?.(page).then(
        () => "",
        (error: Error) => String(error).slice(0, 500),
      );
      await shot(page, `${screen.name}-${width}`, screen.full);
      if (failed) writeFileSync(`${OUT}/${screen.name}-${width}-erro.json`, JSON.stringify(failed));
    }
    const axe = await expectAccessible(page).then(
      () => "ok",
      (error: Error) => String(error).slice(0, 1500),
    );
    writeFileSync(`${OUT}/axe-${screen.name}.json`, JSON.stringify(axe));
  });
}

test("celular deitado", async ({ page }) => {
  await page.setViewportSize({ width: 740, height: 360 });
  await open(page, "/aprender/sincro");
  await expect(page.locator(".lesson-count")).toBeVisible();
  await shot(page, "deitado-740");
});
