import { expect, test, type Page } from "@playwright/test";
import { expectAccessible, mockSession } from "./support.ts";
import { mockApi } from "./layoutMocks.ts";
import { ERA_DATA, ERA_PAGES } from "./eraMocks.ts";
import { ALL_ERAS, openFilters, VRAINS_DATA } from "./vrainsMocks.ts";

async function open(page: Page, path: string, { loggedIn = true, data = VRAINS_DATA } = {}) {
  await mockSession(page, { loggedIn, eras: ALL_ERAS });
  await mockApi(page, 0, data);
  await page.goto(path);
}

const eraTabs = (page: Page) => page.getByRole("group", { name: "Época", exact: true });

test("com a época fechada, nenhuma tela fala dela nem do Link", async ({ page }) => {
  await mockSession(page, { loggedIn: true, eras: ALL_ERAS.slice(0, -1) });
  await mockApi(page, 0, ERA_DATA);
  for (const [path, name] of [...ERA_PAGES, ["/loja?epoca=vrains", "Loja"]]) {
    await page.goto(path ?? "");
    await expect(page.locator("main h1")).toBeVisible();
    await page.waitForLoadState("networkidle");
    await expect(page.locator("body"), name).not.toContainText(/VRAINS|Ciberso|\bLink\b/);
  }
  await page.goto("/cartas");
  await page.getByRole("button", { name: /^Filtros/ }).click();
  const sheet = page.getByRole("dialog", { name: "Filtros" });
  await expect(sheet.getByLabel("Nível ou Classe", { exact: true })).toBeVisible();
  await expect(sheet.getByRole("group", { name: "Setas de Link" })).toHaveCount(0);
  await expect(sheet).not.toContainText(/VRAINS|Ciberso|\bLink\b/);
});

test("quem chega vê as seis épocas no leque e a frase que vai até o VRAINS", async ({ page }) => {
  await open(page, "/", { loggedIn: false });
  await expect(page.locator(".showcase img")).toHaveCount(6);
  await expect(page.getByText("do primeiro anime até o VRAINS")).toBeVisible();
  await page.goto("/entrar");
  await expect(page.getByText("Duele com as cartas do primeiro anime até o VRAINS")).toBeVisible();
  await expect(page.locator(".sign-in-fan img").last()).toHaveAttribute("src", /\/1861629\.webp$/);
});

test("a novidade do VRAINS aparece até para quem fechou a do DM, e some quando a pessoa fecha", async ({
  page,
}) => {
  await page.addInitScript(() => {
    if (!localStorage.getItem("gx-novidade-das-epocas"))
      localStorage.setItem("gx-novidade-das-epocas", "dm");
  });
  await open(page, "/");
  const news = page.getByRole("region", { name: "Chegou a era VRAINS" });
  await expect(news.getByRole("link", { name: "Ver os rivais novos" })).toHaveAttribute(
    "href",
    "/personagens?epoca=vrains",
  );
  await expectAccessible(page);
  await news.getByRole("button", { name: "Fechar" }).click();
  await expect(news).toHaveCount(0);
  await page.reload();
  await expect(page.getByRole("heading", { level: 1, name: /^Olá/ })).toBeVisible();
  await expect(news).toHaveCount(0);
});

test("quem nunca venceu não vê a novidade do VRAINS", async ({ page }) => {
  const characters = VRAINS_DATA["/api/characters"];
  const fresh = characters.characters.map((each) => ({ ...each, wins: 0, status: "unlocked" }));
  await open(page, "/", {
    data: { ...VRAINS_DATA, "/api/characters": { ...characters, characters: fresh } },
  });
  await expect(page.getByRole("link", { name: /^Duelar contra/ })).toBeVisible();
  await expect(page.getByRole("region", { name: /^Chegou a era/ })).toHaveCount(0);
});

test("o filtro de setas acha os Links que têm todas as marcadas, conta no botão e vai no endereço", async ({
  page,
}) => {
  await open(page, "/cartas");
  const status = page.getByRole("region", { name: "Cartas" }).getByRole("status");
  await expect(status).toHaveText("21 cartas");
  const sheet = await openFilters(page);
  await expect(page).toHaveURL(/seta=132/);
  await expect(status).toHaveText("4 cartas");
  await expect(sheet.getByRole("button", { name: "Seta para cima", exact: true })).toHaveAttribute(
    "aria-pressed",
    "true",
  );
  await sheet.getByLabel("Nível, Classe ou Link").selectOption("3");
  await expect(status).toHaveText("3 cartas");
  await sheet.getByLabel("Nível, Classe ou Link").selectOption("2");
  await sheet.getByRole("button", { name: "Limpar as setas" }).click();
  await expect(status).toHaveText("3 cartas");
  await expect(page).not.toHaveURL(/seta=/);
  await sheet.getByLabel("Nível, Classe ou Link").selectOption("");
  await sheet.getByLabel("Categoria").selectOption("Link");
  await sheet.getByLabel("Tipo de monstro").selectOption("Cyberse");
  await expect(status).toHaveText("16 cartas");

  await page.goto("/cartas?seta=132");
  await expect(page.getByRole("button", { name: /^Filtros/ })).toContainText("1");
  await page.getByRole("button", { name: "Limpar filtros" }).click();
  await expect(status).toHaveText("21 cartas");
});

test("as setas do filtro funcionam pelo teclado", async ({ page }) => {
  await open(page, "/cartas");
  await page.getByRole("button", { name: /^Filtros/ }).click();
  const arrows = page.getByRole("group", { name: "Setas de Link" });
  await arrows.getByRole("button", { name: "Seta para cima à esquerda" }).focus();
  await page.keyboard.press("Tab");
  await page.keyboard.press("Space");
  const up = arrows.getByRole("button", { name: "Seta para cima", exact: true });
  await expect(up).toBeFocused();
  await expect(up).toHaveAttribute("aria-pressed", "true");
  await expect(arrows.getByRole("button", { pressed: true })).toHaveCount(1);
});

test("a carta Link mostra o número e as setas no lugar da DEF", async ({ page }) => {
  await open(page, "/cartas?carta=21");
  const detail = page.getByRole("dialog").or(page.locator(".detail")).first();
  await expect(detail.getByRole("heading", { name: "Decodificar Transmissor" })).toBeVisible();
  await expect(detail).toContainText("Link 3");
  await expect(detail).toContainText("setas para cima, baixo à direita e baixo à esquerda");
  await expect(detail).toContainText("Ciberso / Link / Efeito");
  await expect(detail).toContainText("VRAINS");
  await expect(detail.locator("dt")).toHaveText(["ATK", "Link"]);
  await expectAccessible(page);
});

test("no editor, os Links ficam num grupo do Extra, e a carta diz Link em vez de DEF", async ({
  page,
}) => {
  await open(page, "/decks/9");
  await expect(page.getByRole("heading", { name: "Main Deck 3 · Extra Deck 15" })).toBeVisible();
  const links = page.locator(".deck-group.frame-link");
  await expect(links.getByRole("heading")).toHaveText("Link 15");
  await links.getByRole("button", { name: /^Decodificar Transmissor/ }).click();
  await expect(page.getByText("Trevas · Link 3 · ATK 2300")).toBeVisible();
  await expect(page.locator("main")).toContainText("VRAINS");
});

test("a loja, o conversor e as salas ganham a época nova", async ({ page }) => {
  await open(page, "/loja");
  const status = page.getByRole("search").getByRole("status");
  await expect(status).toHaveText("13 pacotes");
  await eraTabs(page).getByRole("button", { name: "VRAINS" }).click();
  await expect(status).toHaveText("4 de 13 pacotes");
  await expect(page).toHaveURL(/epoca=vrains/);
  await page.reload();
  await expect(status).toHaveText("4 de 13 pacotes");

  await page.goto("/loja/conversor");
  const prizes = page.getByRole("group", { name: "Época da carta que sai" }).getByRole("button");
  await expect(prizes).toHaveCount(5);
  await expect(prizes.last()).toHaveAccessibleName("VRAINS");

  await page.goto("/salas");
  await expect(page.getByLabel("Limite de época").locator("option")).toHaveText([
    "Decks só de DM",
    "Decks só de DM e GX",
    "Decks até o 5D's",
    "Decks até o ZEXAL",
    "Decks até o Arc-V",
    "Sem limite",
  ]);
});

test("coleção, rivais e campeonatos contam o VRAINS", async ({ page }) => {
  await open(page, "/colecao");
  await expect(page.locator(".era-progress li")).toHaveCount(6);
  await expect(page.locator(".era-progress li").last()).toHaveText("VRAINS14,6%");

  await page.goto("/personagens");
  await eraTabs(page).getByRole("button", { name: "VRAINS 3 de 12" }).click();
  await expect(page.getByRole("heading", { name: "Avatares da LINK VRAINS" })).toBeVisible();
  await expect(page.getByText("Ciclone de Dados")).toBeVisible();

  await page.goto("/desafios");
  await eraTabs(page)
    .getByRole("button", { name: /^VRAINS/ })
    .click();
  await expect(page.getByText("Final do LINK VRAINS")).toBeVisible();
});

test("trocar de época acende a aba na hora, sem esperar a lista de pacotes", async ({ page }) => {
  for (const [path, list] of [
    ["/loja", "ul.shelf > li"],
    ["/colecao/pacotes", "ul.pack-shelf > li"],
  ] as const) {
    await open(page, path);
    await expect(page.locator(list).first()).toBeVisible();
    const before = await page.locator(list).count();
    const atOnce = await eraTabs(page)
      .getByRole("button", { name: /^VRAINS/ })
      .evaluate(async (tab: HTMLElement, items) => {
        tab.click();
        await Promise.resolve();
        return { pressed: tab.ariaPressed, packs: document.querySelectorAll(items).length };
      }, list);
    expect(atOnce, path).toEqual({ pressed: "true", packs: before });
    await expect.poll(() => page.locator(list).count(), path).toBeLessThan(before);
  }
});
