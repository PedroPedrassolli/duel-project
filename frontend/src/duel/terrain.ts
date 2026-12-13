import type { CardSummary } from "../catalog/cards.ts";
import type { Side } from "./api.ts";

export function terrainImage(sides: Side[], cards: Map<number, CardSummary>) {
  const field = sides.map((side) => side.field_spell).find((card) => card?.code && !card.face_down);
  return field?.code === undefined ? undefined : cards.get(field.code)?.image;
}
