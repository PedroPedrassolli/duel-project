import { CardImage } from "../catalog/CardImage.tsx";
import { displayName } from "../catalog/cards.ts";
import type { Props } from "./boardTypes.ts";
import type { Pile, PileCard } from "./piles.ts";
import { pileKey, pileNotes } from "./pileNotes.ts";

type PileListProps = Props & { pile: Pile; onShow: (place: string, code: number) => void };

export function PileList(props: PileListProps) {
  const { pile } = props;
  const notes = pileNotes(props.view.events ?? [], props.view.turn);
  if (pile.cards.length === 0) return <p className="pile-empty">{pile.empty}</p>;
  return (
    <ul className="pile-list" aria-label={pile.title} tabIndex={0}>
      {pile.cards.map((item) => (
        <li key={item.place}>
          <PileRow {...props} item={item} note={noteOf(item, notes)} />
        </li>
      ))}
    </ul>
  );
}

function noteOf({ card, place }: PileCard, notes: Map<string, string>) {
  if (card.up) return "com a face para cima";
  const [team = 0, location = 0] = place.split("-").map(Number);
  return notes.get(pileKey(team, location, card.code ?? 0));
}

function PileRow(props: PileListProps & { item: PileCard; note?: string }) {
  const { card, place } = props.item;
  const { code } = card;
  if (!code)
    return (
      <span className="pile-card">
        <span className="card back" aria-hidden="true" />
        Carta virada para baixo
      </span>
    );
  const data = props.cards.get(code);
  return (
    <button type="button" className="pile-card" onClick={() => props.onShow(place, code)}>
      <CardImage card={data} size="p" width={44} height={64} />
      <span className="pile-text">
        {data ? displayName(data, props.language) : `Carta ${code}`}
        {props.note && <span className="pile-note">{props.note}</span>}
      </span>
    </button>
  );
}
