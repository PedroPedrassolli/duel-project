import type { Side } from "./api.ts";

const LOCATIONS = { monsters: 4, spells: 8 };

export type Link = { from: string; to: string };

export function cardLinks(sides: Side[]): Link[] {
  return sides.flatMap((side) =>
    (["monsters", "spells"] as const).flatMap((zone) =>
      side[zone].flatMap((card, index) =>
        card && !card.face_down
          ? (card.links ?? []).map((link) => ({
              from: `${side.team}-${LOCATIONS[zone]}-${index}`,
              to: `${link.team}-${LOCATIONS[link.zone]}-${link.sequence}`,
            }))
          : [],
      ),
    ),
  );
}
