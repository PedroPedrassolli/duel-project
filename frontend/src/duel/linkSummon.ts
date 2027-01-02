import type { CardSummary } from "../catalog/api.ts";
import type { Prompt } from "./api.ts";
import { list, type PromptCard } from "./promptParts.ts";

const LINK_MATERIALS = 533;
const ON_TABLE = [2, 4, 8];

export type LinkMaterials = {
  places: Map<string, number>;
  codes: number[];
  chosen: string[];
  ready: boolean;
  cancelable: boolean;
  heading: string;
  line: string;
};

const placeOf = (card: PromptCard) => `${card.controller}-${card.location}-${card.sequence}`;

export function linkMaterials(
  prompt: Prompt | undefined,
  cards: Map<number, CardSummary>,
  summoned?: CardSummary,
): LinkMaterials | undefined {
  if (prompt?.type !== "select_unselect_card" || Number(prompt.hint) !== LINK_MATERIALS)
    return undefined;
  const chosen = list(prompt, "unselectable");
  const all = [...list(prompt, "selectable"), ...chosen];
  if (!all.every((card) => ON_TABLE.includes(card.location))) return undefined;
  const ready = Boolean(prompt.finishable);
  const ratings = chosen.map((card) => cards.get(card.code)?.link ?? 1);
  const sum = summoned?.link && (ready ? summoned.link : bestSum(ratings, summoned.link));
  return {
    places: new Map(all.map((card, index) => [placeOf(card), index])),
    codes: all.map((card) => card.code),
    chosen: chosen.map(placeOf),
    ready,
    cancelable: Boolean(prompt.cancelable),
    heading: summoned?.link ? `Soma ${sum} de ${summoned.link}` : "Matérias de Link",
    line: ready ? "Toque em Invocar" : "Toque nos monstros que brilham",
  };
}

export function bestSum(ratings: number[], needed: number) {
  let sums = [0];
  for (const rating of ratings) sums = [...new Set(sums.flatMap((sum) => [sum + 1, sum + rating]))];
  return Math.max(0, ...sums.filter((sum) => sum <= needed));
}
