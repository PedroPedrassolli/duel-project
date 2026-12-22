import type { CardSummary } from "../catalog/api.ts";

export const ERAS = [
  { id: "gx", name: "DM e GX", short: "GX" },
  { id: "5ds", name: "5D's", short: "5D's" },
  { id: "zexal", name: "ZEXAL", short: "ZEXAL" },
  { id: "arcv", name: "Arc-V", short: "Arc-V" },
] as const;

export type EraId = (typeof ERAS)[number]["id"];

const BONUS_PER_ERA = 0.5;

export const isEra = (value: string | null | undefined): value is EraId =>
  ERAS.some((era) => era.id === value);

export const hasEras = (cards: CardSummary[]) => cards.some((card) => card.era !== undefined);

export function groupByEra<T>(items: T[], eraOf: (item: T) => string | undefined) {
  const groups = ERAS.map(({ id, name }) => ({
    id: String(id),
    name: String(name),
    items: items.filter((item) => eraOf(item) === id),
  }));
  const others = { id: "", name: "", items: items.filter((item) => !isEra(eraOf(item))) };
  return [others, ...groups].filter((group) => group.items.length > 0);
}

export const eraName = (id: string | undefined) => ERAS.find((era) => era.id === id)?.name;

const eraIndex = (id: string | undefined) => ERAS.findIndex((era) => era.id === id);

export const erasBehind = (deck: string | undefined, rival: string | undefined) =>
  Math.max(eraIndex(rival) - Math.max(eraIndex(deck), 0), 0);

export const eraBonus = (bonus: number, behind: number) =>
  Math.round(bonus * behind * BONUS_PER_ERA);

export function newestEra(cards: (CardSummary | undefined)[]) {
  return ERAS[Math.max(-1, ...cards.map((card) => eraIndex(card?.era)))]?.id;
}
