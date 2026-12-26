import { useState } from "react";
import { ERA_IDS, fitsEraLimit, isEra, type EraId } from "../eras/eras.ts";
import type { DeckSummary } from "./api.ts";
import { deckSizeProblem, lastUsedDeck } from "./deck.ts";

export type DeckChoice = {
  era: EraId | undefined;
  listed: DeckSummary[];
  deck: DeckSummary | undefined;
};

const eraOf = (deck: DeckSummary | undefined): EraId => (isEra(deck?.era) ? deck.era : "gx");

export const deckArt = (deck: DeckSummary | undefined) =>
  deck?.cover?.[0] === undefined ? undefined : { image: deck.cover[0] };

export function decksByEra(decks: DeckSummary[]) {
  return Object.fromEntries(
    ERA_IDS.map((id) => {
      const count = decks.filter((deck) => eraOf(deck) === id).length;
      return [id, count === 1 ? "1 deck" : `${count} decks`];
    }),
  );
}

export function chooseDeck(decks: DeckSummary[], deckId: string, wanted?: EraId): DeckChoice {
  const find = (list: DeckSummary[]) => list.find((deck) => String(deck.id) === deckId) ?? list[0];
  const divided = decks.some((deck) => isEra(deck.era));
  const era = divided ? (wanted ?? eraOf(find(decks))) : undefined;
  const listed = era ? decks.filter((deck) => eraOf(deck) === era) : decks;
  return { era, listed, deck: find(listed) };
}

export function suggestedDeck(decks: DeckSummary[], limit: EraId | null | undefined) {
  const usable = decks.filter(
    (deck) => fitsEraLimit(deck.era, limit) && !deckSizeProblem(deck.counts),
  );
  const last = lastUsedDeck(usable);
  return usable.find((deck) => deck.id === last) ?? usable[0] ?? decks[0];
}

export function useDeckChoice(decks: DeckSummary[], start: string) {
  const [deckId, setDeckId] = useState(start);
  const [era, setEra] = useState<EraId>();
  return { ...chooseDeck(decks, deckId, era), pick: setDeckId, setEra };
}
