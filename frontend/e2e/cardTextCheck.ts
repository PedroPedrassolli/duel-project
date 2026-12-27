import { expect, type Page } from "@playwright/test";

export async function expectWholeText(page: Page) {
  const dialog = page.getByRole("dialog");
  const paragraphs = dialog.locator(".card-text .text");
  await expect(paragraphs).toHaveCount(2);
  await expect(dialog.getByRole("heading", { name: "Efeito de Pêndulo · Escala 4" })).toBeVisible();
  await expect(dialog.getByRole("heading", { name: "Efeito do monstro" })).toBeVisible();
  const hidden = await paragraphs.last().evaluate((paragraph) => {
    paragraph.scrollIntoView({ block: "end" });
    const box = paragraph.getBoundingClientRect();
    const last = document.elementFromPoint(box.left + 4, box.bottom - 4);
    return last !== paragraph;
  });
  expect(hidden, "o fim do texto não aparece nem rolando").toBe(false);
}
