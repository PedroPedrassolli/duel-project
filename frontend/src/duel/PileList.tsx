import { useState } from "react";
import { CardImage } from "../catalog/CardImage.tsx";
import { displayName } from "../catalog/cards.ts";
import { LinkRating } from "../catalog/LinkRating.tsx";
import { pickVerb } from "./actionable.ts";
import type { Props } from "./boardTypes.ts";
import { LitMark } from "./LitMark.tsx";
import { type Pile, type PileCard, usableIn } from "./piles.ts";
import { pileKey, pileNotes } from "./pileNotes.ts";

type PileListProps = Props & { pile: Pile; onShow: (place: string, code: number) => void };

export function PileList(props: PileListProps) {
  const { pile } = props;
  const [onlyUsable, setOnlyUsable] = useState(false);
  const notes = pileNotes(props.view.events ?? [], props.view.turn);
  if (pile.cards.length === 0) return <p className="pile-empty">{pile.empty}</p>;
  const usable = usableIn(pile, props.actionable);
  const verb = pickVerb(props.view.prompt);
  const others = pile.cards.filter((item) => !usable.includes(item));
  const filtering = onlyUsable && usable.length > 0;
  return (
    <div className="pile-body">
      {usable.length > 0 && (
        <div className="pile-usable">
          <p>
            <LitMark /> {usableText(usable.length, pile.cards.length, verb)}
          </p>
          {others.length > 0 && (
            <button type="button" onClick={() => setOnlyUsable(!filtering)}>
              {filtering ? "Ver todas" : usable.length === 1 ? "Ver só ela" : "Ver só elas"}
            </button>
          )}
        </div>
      )}
      <ul className="pile-list" aria-label={pile.title} tabIndex={0}>
        {(filtering ? usable : [...usable, ...others]).map((item) => (
          <li key={item.place}>
            <PileRow {...props} item={item} note={noteOf(item, notes)} />
          </li>
        ))}
      </ul>
    </div>
  );
}

function usableText(usable: number, total: number, verb: string) {
  if (total === 1) return `Dá para ${verb} esta carta`;
  if (usable === total) return `Dá para ${verb} todas estas cartas`;
  return `Dá para ${verb} ${usable} de ${total}`;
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
  const chosen = props.chosen?.has(place);
  const usable = props.actionable?.has(place);
  return (
    <button
      type="button"
      className="pile-card"
      data-actionable={usable || undefined}
      data-chosen={chosen || undefined}
      onClick={() => props.onShow(place, code)}
    >
      <CardImage card={data} size="p" width={44} height={64} />
      <span className="pile-text">
        {data ? displayName(data, props.language) : `Carta ${code}`}
        {data?.link !== undefined && <LinkRating card={data} />}
        {props.note && <span className="pile-note">{props.note}</span>}
      </span>
      {chosen ? (
        <span className="pile-use">Escolhida</span>
      ) : (
        usable && (
          <span className="pile-use">
            <LitMark /> {pickVerb(props.view.prompt) === "usar" ? "Usar" : "Escolher"}
          </span>
        )
      )}
    </button>
  );
}
