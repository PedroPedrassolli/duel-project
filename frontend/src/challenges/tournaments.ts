import { FIRST_ERA, groupByEra, type EraId } from "../eras/eras.ts";
import type { Mission } from "./api.ts";

export type Tournament = Mission & { era: EraId };

export const isTournament = (mission: Mission): mission is Tournament => Boolean(mission.era);

export function doneByEra(tournaments: Tournament[]) {
  return Object.fromEntries(
    groupByEra(tournaments).map(({ id, items }) => [
      id,
      `${items.filter((item) => item.done).length} de ${items.length}`,
    ]),
  );
}

export function eraInProgress(tournaments: Tournament[]): EraId {
  const missing = tournaments.filter((tournament) => !tournament.done);
  const most = Math.max(...missing.map((tournament) => tournament.progress));
  return missing.find((tournament) => tournament.progress === most)?.era ?? FIRST_ERA;
}
