import { expect, test } from "@playwright/test";
import { signIn } from "./support.ts";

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
