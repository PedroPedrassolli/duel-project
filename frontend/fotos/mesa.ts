import { readFileSync } from "node:fs";
import { MATCH } from "../e2e/layoutMocks.ts";

const data = JSON.parse(readFileSync(new URL("./mesa.json", import.meta.url), "utf8"));
export const CARDS = data as object[];
const up = (code: number, atk: number, def?: number) => ({ code, face_down: false, defense: false, atk, def });
const none = [null, null, null, null, null, null, null];
const at = (spots: Record<number, unknown>) => none.map((_, index) => spots[index] ?? null);
const [mine, theirs] = MATCH.view.sides;

export const LINK_MATCH = {
  ...MATCH,
  view: {
    ...MATCH.view,
    links: true,
    sides: [
      {
        ...mine,
        extra: 9,
        extra_cards: [{ code: 5043010 }, { code: 98978921 }],
        hand: [{ code: 46986414 }, { code: 83764718 }, { code: 46986414 }, { code: 83764718 }, { code: 46986414 }],
        monsters: at({ 0: up(44508094, 2500, 2000), 2: up(98978921, 300), 5: up(1861629, 2300) }),
        spells: [{ face_down: true, defense: false }, null, { face_down: true, defense: false }, null, null],
      },
      {
        ...theirs,
        extra: 12,
        monsters: at({ 1: up(46986414, 2500, 2100), 3: up(5043010, 2500), 5: up(31833038, 3000) }),
        spells: [null, { face_down: true, defense: false }, null, null, null],
      },
    ],
    events: [{ id: 1, type: "summon", controller: 1, code: 31833038 }],
  },
};
export const SEM_LINK = {
  ...LINK_MATCH,
  view: {
    ...LINK_MATCH.view,
    links: undefined,
    sides: LINK_MATCH.view.sides.map((side) => ({ ...side, monsters: [up(44508094, 2500, 2000), null, up(46986414, 2500, 2100), null, null] })),
  },
};
