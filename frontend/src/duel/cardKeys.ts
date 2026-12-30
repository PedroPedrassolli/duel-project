import type { HandCard } from "./api.ts";

export function cardKeys(cards: HandCard[]) {
  const copies = new Map<number, number>();
  return cards.map((card) => {
    const code = card.code ?? 0;
    const copy = (copies.get(code) ?? 0) + 1;
    copies.set(code, copy);
    return `${code}-${copy}`;
  });
}
