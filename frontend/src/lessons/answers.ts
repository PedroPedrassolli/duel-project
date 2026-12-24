import type { Place, Prompt } from "../duel/api.ts";

type Answer = Record<string, unknown>;

const LISTS: Record<string, string> = {
  summon: "summonable",
  spsummon: "spsummonable",
  reposition: "repositionable",
  mset: "msetable",
  sset: "ssetable",
  activate: "activatable",
  attack: "attackable",
};

const plain = (answer: Answer) =>
  JSON.stringify(
    Object.entries(answer)
      .map(([key, value]) => [key, Array.isArray(value) ? value.toSorted() : value])
      .toSorted(),
  );

export const sameAnswer = (given: Answer, expected: Answer) => plain(given) === plain(expected);

export function glowingPlaces(prompt: Prompt | undefined, answer: Answer): Set<string> {
  const list = LISTS[String(answer.command)];
  const card = list ? (prompt?.[list] as Place[] | undefined)?.[Number(answer.index)] : undefined;
  if (!card) return new Set();
  const pile = `${card.controller}-${card.location}`;
  return new Set([pile, `${pile}-${card.sequence}`]);
}
