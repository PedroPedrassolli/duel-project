import { expect, type Page } from "@playwright/test";

export async function signIn(page: Page, email: string) {
  await page.goto("/entrar");
  await page.getByLabel("E-mail").fill(email);
  await page.getByLabel("Senha", { exact: true }).fill("duelista123");
  await page.getByRole("main").getByRole("button", { name: "Entrar" }).click();
  await expect(page.getByRole("navigation", { name: "Principal" })).toContainText("Jogar");
}

export async function answerWhatIsAsked(page: Page) {
  const dialog = page
    .getByRole("dialog")
    .filter({ has: page.getByRole("button", { name: "Ver a mesa" }) })
    .filter({ hasNot: page.getByRole("link", { name: "Ver o replay" }) });
  if (!(await dialog.isVisible())) return false;
  const decline = dialog.getByRole("button", { name: /^(Não encadear|Não)$/ });
  const confirm = dialog.getByRole("button", { name: "Confirmar" });
  if (await decline.count()) {
    await decline.first().click({ timeout: 2_000 });
  } else if (await confirm.count()) {
    const free = dialog.locator("input:not(:checked):not(:disabled)");
    while ((await confirm.isDisabled()) && (await free.count())) {
      await free.first().check({ timeout: 2_000 });
    }
    await confirm.click({ timeout: 2_000 });
  } else {
    await dialog
      .getByRole("button")
      .filter({ hasNotText: "Ver a mesa" })
      .first()
      .click({ timeout: 2_000 });
  }
  return true;
}

export async function whileDeclining(page: Page, step: () => Promise<unknown>) {
  const reopen = page.getByRole("button", { name: /^Responder:/ });
  await expect(async () => {
    if (!(await answerWhatIsAsked(page)) && (await reopen.isVisible())) {
      await reopen.click({ timeout: 2_000 });
    }
    await step();
  }).toPass({ timeout: 30_000 });
}

export async function surrender(page: Page) {
  await whileDeclining(page, () =>
    page.getByRole("button", { name: "Desistir" }).click({ timeout: 2_000 }),
  );
  await page
    .getByRole("dialog", { name: "Desistir do duelo?" })
    .getByRole("button", { name: "Desistir" })
    .click();
}
