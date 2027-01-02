import type { Side } from "./api.ts";
import { sameZone } from "./linkArrows.ts";

export const lockedZones = (sides: Side[]) =>
  new Set(
    sides.flatMap(({ team, locked = [] }) =>
      locked.flatMap(([location, sequence]) => {
        const place = `${team}-${location}-${sequence}`;
        return [place, sameZone(place) ?? place];
      }),
    ),
  );
