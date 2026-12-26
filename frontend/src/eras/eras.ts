import type { CardSummary } from "../catalog/api.ts";

const NEW_ERAS = [
  { id: "5ds", name: "5D's", short: "5D's" },
  { id: "zexal", name: "ZEXAL", short: "ZEXAL" },
  { id: "arcv", name: "Arc-V", short: "Arc-V" },
] as const;

export const JOINED_ERAS = [{ id: "gx", name: "DM e GX", short: "GX" }, ...NEW_ERAS] as const;

export const SPLIT_ERAS = [
  { id: "dm", name: "DM", short: "DM" },
  { id: "gx", name: "GX", short: "GX" },
  ...NEW_ERAS,
] as const;

export type Eras = typeof JOINED_ERAS | typeof SPLIT_ERAS;

export type EraId = (typeof SPLIT_ERAS)[number]["id"];

export const ERA_IDS: EraId[] = SPLIT_ERAS.map((era) => era.id);

export const isEra = (value: string | null | undefined): value is EraId =>
  ERA_IDS.some((id) => id === value);

export const hasEras = (cards: CardSummary[]) => cards.some((card) => card.era !== undefined);

export const firstEra = (items: { era?: string }[]) =>
  ERA_IDS.find((id) => items.some((item) => item.era === id));

export function groupByEra<T>(eras: Eras, items: T[], eraOf: (item: T) => string | undefined) {
  const groups = eras.map(({ id, name }) => ({
    id: String(id),
    name: String(name),
    items: items.filter((item) => eraOf(item) === id),
  }));
  const others = { id: "", name: "", items: items.filter((item) => !isEra(eraOf(item))) };
  return [others, ...groups].filter((group) => group.items.length > 0);
}

export const eraName = (eras: Eras, id: string | undefined) =>
  eras.find((era) => era.id === id)?.name;

const eraIndex = (id: string | undefined) => ERA_IDS.findIndex((era) => era === id);

const deckIndex = (deck: string | undefined) => eraIndex(isEra(deck) ? deck : "gx");

export const erasBehind = (deck: string | undefined, rival: string | undefined) =>
  Math.max(eraIndex(rival) - deckIndex(deck), 0);

export function eraLimitText(limit: EraId) {
  if (limit === "dm") return "Decks só de DM";
  return limit === "gx" ? "Decks só de DM e GX" : `Decks até o ${eraName(SPLIT_ERAS, limit)}`;
}

export const fitsEraLimit = (deck: string | undefined, limit: EraId | null | undefined) =>
  !limit || eraIndex(limit) >= deckIndex(deck);

export function eraLimitProblem(deck: string | undefined, limit: EraId | null | undefined) {
  if (!limit || fitsEraLimit(deck, limit)) return undefined;

  const accepted = { dm: "DM", gx: "DM e GX" }[limit as string];
  const own = eraName(SPLIT_ERAS, isEra(deck) ? deck : "gx");
  return `Este deck tem carta do ${own}, e a sala só aceita ${accepted ?? `até o ${eraName(SPLIT_ERAS, limit)}`}.`;
}

export const eraBonus = (bonus: number, behind: number, percent = 0) =>
  Math.round((bonus * behind * percent) / 100);

export function newestEra(cards: (CardSummary | undefined)[]) {
  return ERA_IDS[Math.max(-1, ...cards.map((card) => eraIndex(card?.era)))];
}
