import type { CardSummary } from "../catalog/api.ts";

export const ERAS = [
  { id: "dm", name: "DM", short: "DM" },
  { id: "gx", name: "GX", short: "GX" },
  { id: "5ds", name: "5D's", short: "5D's" },
  { id: "zexal", name: "ZEXAL", short: "ZEXAL" },
  { id: "arcv", name: "Arc-V", short: "Arc-V" },
  { id: "vrains", name: "VRAINS", short: "VRAINS" },
] as const;

export type EraId = (typeof ERAS)[number]["id"];
export type Era = { id: EraId; name: string; short: string };

export const FIRST_ERA = ERAS[0].id;

const BEFORE_VRAINS = ERAS.filter(({ id }) => id !== "vrains");

export const shownEras = (ids: readonly EraId[] | undefined): readonly Era[] =>
  ids ? ERAS.filter(({ id }) => ids.includes(id)) : BEFORE_VRAINS;

export const showsVrains = (eras: readonly Era[]) => eras.some(({ id }) => id === "vrains");

export const lastEra = (eras: readonly Era[]): Era => eras.at(-1) ?? ERAS[0];

export const cardRange = (eras: readonly Era[]) => `do primeiro anime até o ${lastEra(eras).name}`;

export const ifShown = (era: EraId | "", eras: readonly Era[]) =>
  eras.some(({ id }) => id === era) ? era : "";

export const isEra = (value: string | null | undefined): value is EraId =>
  ERAS.some((era) => era.id === value);

export const eraName = (id: EraId) => ERAS.find((era) => era.id === id)?.name;

export function groupByEra<T extends { era: EraId }>(items: T[]) {
  return ERAS.map(({ id, name }) => ({
    id,
    name,
    items: items.filter((item) => item.era === id),
  })).filter((group) => group.items.length > 0);
}

export const countByEra = <T extends { era?: EraId }>(items: T[], done: (item: T) => boolean) =>
  Object.fromEntries(
    ERAS.map(({ id }) => {
      const own = items.filter((item) => item.era === id);
      return [id, `${own.filter(done).length} de ${own.length}`];
    }),
  );

const eraIndex = (id: EraId) => ERAS.findIndex((era) => era.id === id);

export const deckEra = (deck: { era?: EraId } | undefined): EraId => deck?.era ?? FIRST_ERA;

export const erasBehind = (deck: EraId, rival: EraId) =>
  Math.max(eraIndex(rival) - eraIndex(deck), 0);

export function eraLimitText(limit: EraId) {
  if (limit === "dm") return "Decks só de DM";
  return limit === "gx" ? "Decks só de DM e GX" : `Decks até o ${eraName(limit)}`;
}

export const fitsEraLimit = (deck: EraId, limit: EraId | null | undefined) =>
  !limit || eraIndex(limit) >= eraIndex(deck);

export function eraLimitProblem(deck: EraId, limit: EraId | null | undefined) {
  if (!limit || fitsEraLimit(deck, limit)) return undefined;

  const accepted = { dm: "DM", gx: "DM e GX" }[limit as string] ?? `até o ${eraName(limit)}`;
  return `Este deck tem carta do ${eraName(deck)}, e a sala só aceita ${accepted}.`;
}

export const eraBonus = (bonus: number, behind: number, percent: number) =>
  Math.round((bonus * behind * percent) / 100);

export const newestEra = (cards: (CardSummary | undefined)[]) =>
  ERAS.findLast((era) => cards.some((card) => card?.era === era.id))?.id;

export function fullRows(count: number) {
  const columns = count > 6 ? 4 : 3;
  return { columns, first: ((columns - (count % columns)) % columns) + 1 };
}
