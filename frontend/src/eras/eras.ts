import type { CardSummary } from "../catalog/api.ts";

export const ERAS = [
  { id: "gx", name: "DM e GX", short: "GX" },
  { id: "5ds", name: "5D's", short: "5D's" },
  { id: "zexal", name: "ZEXAL", short: "ZEXAL" },
  { id: "arcv", name: "Arc-V", short: "Arc-V" },
] as const;

export const hasEras = (cards: CardSummary[]) => cards.some((card) => card.era !== undefined);

export const eraName = (id: string | undefined) => ERAS.find((era) => era.id === id)?.name;

const eraIndex = (id: string | undefined) => ERAS.findIndex((era) => era.id === id);

export function newestEra(cards: (CardSummary | undefined)[]) {
  return ERAS[Math.max(-1, ...cards.map((card) => eraIndex(card?.era)))]?.id;
}
