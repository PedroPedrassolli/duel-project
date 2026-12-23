import type { DeckSummary } from "../decks/api.ts";
import { eraName, fitsEraLimit, type EraId } from "../eras/eras.ts";

const deckOption = (deck: DeckSummary, withEra: boolean) => (
  <option key={deck.id} value={deck.id}>
    {withEra && deck.era ? `${deck.name} (${eraName(deck.era)})` : deck.name}
  </option>
);

export function DeckOptions({ decks, limit }: { decks: DeckSummary[]; limit?: EraId | null }) {
  if (!limit) return decks.map((deck) => deckOption(deck, false));

  const allowed = decks.filter((deck) => fitsEraLimit(deck.era, limit));
  const newer = decks.filter((deck) => !allowed.includes(deck));
  return (
    <>
      {allowed.length > 0 && (
        <optgroup label="Valem nesta sala">
          {allowed.map((deck) => deckOption(deck, true))}
        </optgroup>
      )}
      {newer.length > 0 && (
        <optgroup label="Passam do limite de época">
          {newer.map((deck) => deckOption(deck, true))}
        </optgroup>
      )}
    </>
  );
}
