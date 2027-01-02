import { expect, test } from "@playwright/test";
import { expectFits, expectLoaded } from "../e2e/layoutCheck.ts";
import { signIn } from "./support.ts";

test.describe.configure({ mode: "serial" });

test("com a chave em Admins, só o admin vê o VRAINS, filtra pelas setas e abre um Link", async ({
  browser,
}) => {
  const admin = await (await browser.newContext()).newPage();
  const player = await (await browser.newContext()).newPage();
  await signIn(admin, "crowler@example.com");
  await signIn(player, "zane@example.com");

  await admin.goto("/admin/jogo");
  const key = admin.getByRole("region", { name: "Época VRAINS" });
  await key.getByRole("radio", { name: "Admins" }).check();
  await key.getByLabel("Motivo").fill("Ensaio da época");
  await key.getByRole("button", { name: "Salvar" }).click();
  await expect(key).toContainText("Mudado por Crowler em");

  await admin.getByRole("link", { name: "Coleção" }).first().click();
  await expect(admin.getByRole("button", { name: /^VRAINS/ })).toBeVisible();

  await admin.goto("/cartas?epoca=vrains&busca=Decode+Talker");
  await admin.getByRole("button", { name: "Filtros", exact: true }).click();
  const filters = admin.getByRole("dialog", { name: "Filtros" });
  await filters.getByLabel("Categoria").selectOption({ label: "Link" });
  for (const arrow of ["cima", "baixo à esquerda", "baixo à direita"])
    await filters.getByRole("button", { name: `Seta para ${arrow}`, exact: true }).click();
  await filters.getByRole("button", { name: /^Ver \d+ carta/ }).click();
  await admin.getByRole("button", { name: /^Decodificar Transmissor$/ }).click({ timeout: 10_000 });
  await expect(admin.getByText("Link 3").first()).toBeVisible();

  await player.goto("/cartas?epoca=vrains");
  await expect(player.getByRole("button", { name: "Arc-V", exact: true })).toBeVisible();
  await expect(player.getByRole("button", { name: /^VRAINS/ })).toHaveCount(0);
  await player.getByRole("searchbox").fill("Decode Talker");
  await expect(player.getByText("Nenhuma carta")).toBeVisible();
});

test("com os dados de verdade, as telas do VRAINS ficam inteiras em todos os tamanhos", async ({
  page,
}) => {
  await signIn(page, "crowler@example.com");
  for (const [path, text] of [
    ["/personagens?epoca=vrains", "Avatares da LINK VRAINS"],
    ["/loja?epoca=vrains", "35 de 193 pacotes"],
    ["/colecao/pacotes?epoca=vrains", "35 pacotes"],
    ["/desafios", "de 138 desafios concluídos"],
  ] as const) {
    await page.goto(path);
    await expect(page.getByText(text)).toBeVisible();
    await expectLoaded(page, []);
    await expectFits(page, path);
  }
  await page.goto("/perfil");
  await page.getByRole("button", { name: "Trocar avatar" }).click();
  await page.getByRole("button", { name: "VRAINS 0 de 12" }).click();
  await expect(page.getByText("Cavaleiro de Hanoi")).toBeVisible();
  await expectFits(page, "Trocar avatar");
});
