import type { DeckSummary } from "../decks/api.ts";
import { deckStatus } from "../decks/deck.ts";
import { eraName, fitsEraLimit, type EraId } from "../eras/eras.ts";
import { OptionCard } from "../OptionCard.tsx";

type Props = {
  decks: DeckSummary[];
  chosen: string;
  onChoose: (id: string) => void;
  locked: boolean;
  banlist: boolean;
  limit: EraId | null | undefined;
};

export function DeckOptions({ decks, limit, ...props }: Props) {
  const allowed = decks.filter((deck) => fitsEraLimit(deck.era, limit));
  const newer = decks.filter((deck) => !allowed.includes(deck));
  const groups = [
    { title: "Valem nesta sala", decks: allowed, fits: true },
    { title: "Passam do limite de época", decks: newer, fits: false },
  ].filter((group) => group.decks.length > 0);

  return (
    <div className="room-decks" tabIndex={props.locked ? 0 : undefined}>
      {groups.map((group) => (
        <fieldset key={group.title} className="deck-options" disabled={props.locked}>
          <legend className={limit ? "deck-options-title" : "visually-hidden"}>
            {limit ? group.title : "Seu deck"}
          </legend>
          {group.decks.map((deck) => {
            const status = deckStatus(props.banlist ? deck : { ...deck, valid: true });
            return (
              <OptionCard
                key={deck.id}
                group="room-deck"
                value={deck.id}
                checked={props.chosen === String(deck.id)}
                onChoose={() => props.onChoose(String(deck.id))}
                title={deck.name}
                status={group.fits ? status : { ok: false, label: "Passa do limite" }}
              >
                <span>{status.sizes}</span>
                {deck.era && <span>{eraName(deck.era)}</span>}
              </OptionCard>
            );
          })}
        </fieldset>
      ))}
    </div>
  );
}
