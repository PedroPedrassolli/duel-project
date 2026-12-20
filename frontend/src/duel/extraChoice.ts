import type { PromptCard } from "./promptParts.ts";

const EXTRA = 0x40;

export function isExtraChoice(cards: PromptCard[]) {
  return cards.length > 0 && cards.every((card) => card.location === EXTRA);
}

export function unavailableExtra(extra: number[], offered: PromptCard[]) {
  const left = offered.map((card) => card.code);
  return extra.filter((code) => {
    const index = left.indexOf(code);
    if (index < 0) return true;
    left.splice(index, 1);
    return false;
  });
}
