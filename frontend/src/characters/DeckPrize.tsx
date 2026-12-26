import type { DeckSummary } from "../decks/api.ts";
import { eraBonus, erasBehind } from "../eras/eras.ts";
import { useEraName } from "../eras/useEras.ts";
import { formatNumber } from "../format.ts";
import type { Character } from "./api.ts";

export function DeckPrize({ deck, character }: { deck: DeckSummary; character: Character }) {
  const eraName = useEraName();
  const behind = erasBehind(deck.era, character.era);
  const prize = character.bonus + eraBonus(character.bonus, behind, character.era_bonus);
  return (
    <span className={behind > 0 ? "deck-prize older" : "deck-prize"}>
      {eraName(deck.era) ?? eraName("gx")} · +{formatNumber(prize)} DP
      {behind > 0 && ` (${behind === 1 ? "1 época" : `${behind} épocas`} atrás)`}
    </span>
  );
}
