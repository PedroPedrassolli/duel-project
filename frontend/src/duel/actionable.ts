import type { ChainLink, Place, Prompt } from "./api.ts";

const LISTS = [
  "summonable",
  "spsummonable",
  "repositionable",
  "msetable",
  "ssetable",
  "activatable",
  "attackable",
  "cards",
  "must",
  "selectable",
  "chains",
];

const USES = ["select_idlecmd", "select_battlecmd", "select_chain"];

export const pickVerb = (prompt?: Prompt) =>
  USES.includes(prompt?.type ?? "") ? "usar" : "escolher";

export function actionablePlaces(prompt?: Prompt): Set<string> {
  const places = new Set<string>();
  for (const key of LISTS) {
    const list = prompt?.[key];
    if (Array.isArray(list)) addPlaces(places, list as Place[]);
  }
  return places;
}

export function chainLinksByPlace(chain: ChainLink[] = []): Map<string, number[]> {
  const links = new Map<string, number[]>();
  for (const link of chain) {
    const place = `${link.controller}-${link.location}-${link.sequence}`;
    links.set(place, [...(links.get(place) ?? []), link.link]);
  }
  return links;
}

export function targetPlaces(chain: ChainLink[] = []): Set<string> {
  return addPlaces(new Set<string>(), chain.at(-1)?.targets ?? []);
}

function addPlaces(
  places: Set<string>,
  cards: Pick<Place, "controller" | "location" | "sequence">[],
) {
  for (const card of cards) {
    places.add(`${card.controller}-${card.location}-${card.sequence}`);
    places.add(`${card.controller}-${card.location}`);
  }
  return places;
}
