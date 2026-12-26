import { expect, test } from "@playwright/test";
import { expectAccessible, mockSession } from "./support.ts";
import { mockApi } from "./layoutMocks.ts";
import { ERA_DATA } from "./eraMocks.ts";
import { DM_DATA } from "./dmMocks.ts";

const FIVE = ["DM", "GX", "5D's", "ZEXAL", "Arc-V"];

test("com a era DM fechada, as épocas são as quatro de sempre, em todas as telas", async ({
  page,
}) => {
  await mockSession(page, { loggedIn: true, new_eras: true });
  await mockApi(page, 0, ERA_DATA);
  for (const path of ["/cartas", "/loja", "/colecao/pacotes", "/personagens"]) {
    await page.goto(path);
    const eras = page.getByRole("group", { name: "Época" }).getByRole("button");
    await expect(eras.filter({ hasText: "Arc-V" })).toHaveCount(1);
    const names = await eras.evaluateAll((items) =>
      items.map((item) => item.getAttribute("aria-label")?.replace(/ [\d,]+( de \d+|%)$/, "")),
    );
    expect(names.filter((name) => name !== "Todas")).toEqual(["DM e GX", ...FIVE.slice(2)]);
  }
  await page.goto("/salas");
  await expect(page.getByLabel("Limite de época").locator("option")).toHaveText([
    "Decks só de DM e GX",
    "Decks até o 5D's",
    "Decks até o ZEXAL",
    "Sem limite",
  ]);
});

test("aberta, a loja tem a aba do DM, com os pacotes dele, e a do GX fica só com os do GX", async ({
  page,
}) => {
  await mockSession(page, { loggedIn: true, new_eras: true, dm_era: true });
  await mockApi(page, 0, DM_DATA);
  await page.goto("/loja");

  const eras = page.getByRole("group", { name: "Época" });
  const status = page.getByRole("search").getByRole("status");
  const tiles = page.locator(".pack-tile h2");
  await expect(eras.getByRole("button")).toHaveCount(6);
  await expect(status).toHaveText("9 pacotes");
  await expect(page.locator(".pack-era").first()).toHaveText("DM");

  await eras.getByRole("button", { name: "DM", exact: true }).click();
  await expect(status).toHaveText("2 de 9 pacotes");
  await expect(tiles).toHaveText(["Beginner Monsters", "Beginner Traps"]);
  await expect(page).toHaveURL(/epoca=dm/);
  await page.getByText("Liberados", { exact: true }).click();
  await expect(tiles).toHaveText(["Beginner Monsters"]);
  await expectAccessible(page);

  await page.goto("/loja?epoca=gx");
  await expect(eras.getByRole("button", { name: "GX", exact: true })).toHaveAttribute(
    "aria-pressed",
    "true",
  );
  await expect(tiles).toHaveText(["Poder dos Heróis"]);
});

test("aberta, a coleção mostra as cinco épocas, e Por pacote separa os do DM", async ({ page }) => {
  await mockSession(page, { loggedIn: true, new_eras: true, dm_era: true });
  await mockApi(page, 0, DM_DATA);
  await page.goto("/colecao");
  await expect(page.locator(".era-progress li")).toHaveText([
    /^DM\s*33,7%/,
    /^GX\s*26,2%/,
    /^5D's/,
    /^ZEXAL/,
    /^Arc-V/,
  ]);

  await page.goto("/colecao/pacotes");
  const shelf = page.locator(".pack-shelf").getByRole("listitem");
  await expect(shelf).toHaveCount(9);
  await page.getByRole("group", { name: "Época" }).getByRole("button", { name: /^DM / }).click();
  await expect(shelf).toHaveCount(2);
  await expectAccessible(page);
});

test("aberta, o DM tem a trilha dele, e o deck só do DM ganha mais também contra o GX", async ({
  page,
}) => {
  await mockSession(page, { loggedIn: true, new_eras: true, dm_era: true });
  await mockApi(page, 0, DM_DATA);
  await page.goto("/personagens");

  const eras = page.getByRole("group", { name: "Época" });
  await expect(eras.getByRole("button", { name: "DM 1 de 2" })).toHaveAttribute(
    "aria-pressed",
    "true",
  );
  await expect(
    page.getByRole("region", { name: "Deck inicial · DM Mago e Cavaleiro" }),
  ).toBeVisible();
  await expect(page.getByText("Deck velho, prêmio maior.")).toHaveCount(0);
  await eras.getByRole("button", { name: "GX 0 de 1" }).click();
  await expect(page.getByText("Deck velho, prêmio maior.")).toBeVisible();

  await page.getByRole("button", { name: "Duelar contra Chumley" }).click();
  const dialog = page.getByRole("dialog");
  await dialog.getByRole("button", { name: "DM 1 deck" }).click();
  await expect(dialog.getByRole("radio", { name: /DM · \+60 DP \(1 época atrás\)/ })).toBeChecked();
  await expectAccessible(page);
});

test("aberta, a sala pode aceitar só decks do DM, e o conversor segue com DM e GX juntos", async ({
  page,
}) => {
  await mockSession(page, { loggedIn: true, new_eras: true, dm_era: true });
  await mockApi(page, 0, DM_DATA);
  await page.goto("/salas");
  await expect(page.getByLabel("Limite de época").locator("option").first()).toHaveText(
    "Decks só de DM",
  );
  await expect(page.locator(".era-limit").first()).toHaveText("Decks só de DM");

  await page.goto("/loja/conversor");
  const eras = page.getByRole("group", { name: "Época da carta que sai" });
  await expect(eras.getByRole("button")).toHaveCount(4);
  await expect(eras.getByRole("button", { name: "DM e GX" })).toHaveAttribute(
    "aria-pressed",
    "true",
  );
});

test("a novidade da era DM aparece mesmo para quem já fechou a das outras, até a pessoa fechar", async ({
  page,
}) => {
  await mockSession(page, { loggedIn: true, new_eras: true });
  await mockApi(page, 0, DM_DATA);
  await page.goto("/");
  const old = page.getByRole("region", { name: "Chegaram o 5D's, o ZEXAL e o Arc-V" });
  await old.getByRole("button", { name: "Fechar" }).click();
  await expect(old).toHaveCount(0);

  await mockSession(page, { loggedIn: true, new_eras: true, dm_era: true });
  await page.reload();
  const news = page.getByRole("region", { name: "Chegou a era DM" });
  await expect(news.getByRole("link", { name: "Ver os rivais novos" })).toHaveAttribute(
    "href",
    "/personagens?epoca=dm",
  );
  await expectAccessible(page);
  await news.getByRole("button", { name: "Fechar" }).click();
  await page.reload();
  await expect(page.getByRole("heading", { level: 1 })).toBeVisible();
  await expect(news).toHaveCount(0);
});
