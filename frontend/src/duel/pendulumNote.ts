import type { CardSummary } from "../catalog/api.ts";
import type { Prompt, View } from "./api.ts";
import { linksOn, pointedZones } from "./linkArrows.ts";

const MONSTERS = 4;

function openForExtra(view: View, cards: Map<number, CardSummary>) {
  const own = view.sides[view.you]?.monsters ?? [];
  const theirs = view.sides[1 - view.you]?.monsters ?? [];
  const inExtra = [5, 6].some((zone) => own[zone]);
  if (!inExtra && [5, 6].some((zone) => !own[zone] && !theirs[11 - zone])) return true;
  const pointed = pointedZones(linksOn(view.sides, cards), view.you);
  return [0, 1, 2, 3, 4].some(
    (zone) => !own[zone] && pointed.has(`${view.you}-${MONSTERS}-${zone}`),
  );
}

export function pendulumNote(
  prompt: Prompt | undefined,
  view: View,
  cards: Map<number, CardSummary>,
): string | undefined {
  if (!view.links || prompt?.type !== "select_idlecmd") return undefined;
  const side = view.sides[view.you];
  const scales = [side?.spells[0]?.scale, side?.spells[4]?.scale];
  const [low = 0, high = 0] = scales.map(Number).sort((a, b) => a - b);
  if (scales.includes(undefined)) return undefined;
  const waiting = side?.extra_cards?.some(({ code = 0, up }) => {
    const level = cards.get(code)?.level ?? 0;
    return up && level > low && level < high;
  });
  return waiting && !openForExtra(view, cards)
    ? "Pêndulo do Extra sem zona adicional nem seta livre."
    : undefined;
}
