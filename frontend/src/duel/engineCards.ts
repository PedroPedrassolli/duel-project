import type { CardDetail, CardSummary } from "../catalog/api.ts";
import type { EngineCard } from "./api.ts";

export function withEngineCards(
  byCode: Map<number, CardSummary>,
  extras: (Record<string, EngineCard> | undefined)[],
): Map<number, CardSummary> {
  const cards = extras.flatMap((extra) => Object.values(extra ?? {}));
  if (cards.length === 0) return byCode;
  const merged = new Map(byCode);
  for (const card of cards) merged.set(card.code, { ...card, id: -card.code } satisfies CardDetail);
  return merged;
}

export function engineDetail(card: CardSummary | undefined): CardDetail | undefined {
  return card && card.id < 0 ? (card as CardDetail) : undefined;
}
