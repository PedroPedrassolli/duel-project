import { expect, test } from "@playwright/test";
import { signIn, surrender, whileDeclining } from "./support.ts";

test("a conta nova começa no DM: loja, campeonatos, trilha, deck inicial e duelo", async ({
  page,
}) => {
  await signIn(page, "zane@example.com");

  await page.goto("/loja");
  const shelves = page.getByRole("group", { name: "Época" });
  const packs = { DM: 41, GX: 38, "5D's": 24, ZEXAL: 25, "Arc-V": 30 };
  for (const [era, count] of Object.entries(packs)) {
    await shelves.getByRole("button", { name: era, exact: true }).click();
    await expect(page.getByText(`${count} de 158 pacotes`)).toBeVisible();
  }

  await page.goto("/desafios");
  const tournaments = page.getByRole("region", { name: "Campeonatos" });
  await expect(tournaments.getByRole("listitem")).toContainText([
    "Reino dos Duelistas",
    "Batalha da Cidade",
    "Grande Campeonato KaibaCorp",
  ]);
  await tournaments.getByRole("button", { name: "Arc-V 0 de 3" }).click();
  await expect(tournaments).toContainText("Abre Máquinas do Infinito na loja.");

  await page.goto("/personagens");
  const eras = page.getByRole("group", { name: "Época" });
  await expect(eras.getByRole("button", { name: "DM 0 de 24" })).toHaveAttribute(
    "aria-pressed",
    "true",
  );
  const starter = page.getByRole("region", { name: /^Deck inicial/ });
  await expect(starter).toHaveCount(0);
  await eras.getByRole("button", { name: /^GX/ }).click();
  await expect(starter).toContainText("Heróis e Fusão");
  await eras.getByRole("button", { name: /^DM/ }).click();

  await page.getByRole("button", { name: "Duelar contra Téa" }).click();
  const choice = page.getByRole("dialog", { name: "Duelar contra Téa" });
  await expect(choice.getByRole("radio", { name: /^Mago e Cavaleiro/ })).toBeChecked();
  await choice.getByRole("button", { name: "Começar o duelo" }).click();
  await expect(page).toHaveURL(/\/duelo\/\d+$/, { timeout: 15_000 });

  const skip = page.getByRole("button", { name: "Pular a jogada de Téa" });
  await whileDeclining(page, async () => {
    if (await skip.isVisible()) await skip.click({ timeout: 2_000 });
    await expect(page.getByText(/^Turno \d+, vez de Zane$/).first()).toBeVisible({
      timeout: 2_000,
    });
  });
  await surrender(page);
  await expect(page.getByRole("dialog", { name: "Téa venceu." })).toBeVisible({ timeout: 15_000 });
});
