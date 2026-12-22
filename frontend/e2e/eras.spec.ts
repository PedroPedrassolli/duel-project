import { expect, test } from "@playwright/test";
import { expectAccessible, mockSession } from "./support.ts";
import { mockApi } from "./layoutMocks.ts";
import { ERA_DATA } from "./eraMocks.ts";

test("com a chave fechada, nenhuma tela de cartas fala das novas eras", async ({ page }) => {
  await mockSession(page, { loggedIn: true });
  await mockApi(page);
  for (const path of ["/cartas", "/colecao", "/decks/7"]) {
    await page.goto(path);
    await expect(page.getByRole("search")).toBeAttached();
    await expect(page.getByRole("group", { name: "Época" })).toHaveCount(0);
    await expect(page.locator("body")).not.toContainText(/Xyz|Pêndulo|Classe|Arc-V|ZEXAL/);
  }
});

test("as abas de época separam as cartas, e os filtros ganham Classe, escala e os tipos novos", async ({
  page,
}) => {
  await mockSession(page, { loggedIn: true });
  await mockApi(page, 0, ERA_DATA);
  await page.goto("/cartas");

  const eras = page.getByRole("group", { name: "Época" });
  const status = page.getByRole("region", { name: "Cartas" }).getByRole("status");
  await expect(eras.getByRole("button")).toHaveCount(5);
  await expect(status).toHaveText("4 cartas");
  await eras.getByRole("button", { name: "Arc-V" }).click();
  await expect(status).toHaveText("1 carta");
  await expect(page).toHaveURL(/epoca=arcv/);

  await eras.getByRole("button", { name: "Todas" }).click();
  await page.getByRole("button", { name: "Filtros", exact: true }).click();
  const sheet = page.getByRole("dialog", { name: "Filtros" });
  await sheet.getByLabel("Nível ou Classe").selectOption("4");
  await sheet.getByLabel("Categoria").selectOption("Xyz");
  await expect(status).toHaveText("1 carta");
  await sheet.getByLabel("Categoria").selectOption("");
  await sheet.getByLabel("Nível ou Classe").selectOption("");
  await sheet.getByLabel("Escala de Pêndulo").selectOption("4");
  await expect(status).toHaveText("1 carta");
  await expectAccessible(page);
});

test("a carta Pêndulo mostra a escala, a época e os dois textos; a Xyz mostra Classe", async ({
  page,
}) => {
  await mockSession(page, { loggedIn: true });
  await mockApi(page, 0, ERA_DATA);
  await page.goto("/cartas?carta=4");

  const detail = page.locator("article.detail");
  await expect(detail).toContainText("★ Nível 7");
  await expect(detail).toContainText("◆ Escala 4");
  await expect(detail).toContainText("Arc-V");
  await expect(detail.getByRole("heading", { name: "Efeito de Pêndulo" })).toBeVisible();
  await expect(detail).toContainText("Uma vez por turno, durante a sua Fase Final.");
  await expect(detail.getByRole("heading", { name: "Efeito do monstro" })).toBeVisible();
  await expectAccessible(page);

  await page.goto("/cartas?carta=3");
  await expect(detail).toContainText("★ Classe 4");
  await expect(detail).not.toContainText("Efeito de Pêndulo");
});

test("a coleção conta cada época, e o deck diz a época mais nova e separa o Extra", async ({
  page,
}) => {
  await mockSession(page, { loggedIn: true });
  await mockApi(page, 0, ERA_DATA);
  await page.goto("/colecao");
  const progress = page.locator(".era-progress li");
  await expect(progress).toHaveCount(4);
  await expect(progress.last()).toHaveText("Arc-V0,2%");
  await expectAccessible(page);

  await page.goto("/decks");
  await expect(page.locator(".deck-tile-status")).toContainText("Arc-V");
  await page.goto("/decks/7");
  await expect(page.locator(".deck-status")).toContainText("Arc-V");
  await expect(page.getByRole("heading", { name: /^Sincro/ })).toBeVisible();
  await expect(page.getByRole("heading", { name: /^Xyz/ })).toBeVisible();
  await expectAccessible(page);
});
