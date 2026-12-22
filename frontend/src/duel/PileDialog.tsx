import { useEffect, useRef, useState } from "react";
import { CardImage } from "../catalog/CardImage.tsx";
import { displayName } from "../catalog/cards.ts";
import type { HandCard } from "./api.ts";
import { targetPlaces } from "./actionable.ts";
import type { Pile, Props } from "./boardTypes.ts";
import { pileKey, pileNotes } from "./pileNotes.ts";

type Tab = Pile & { key: string; short: string; team: number; location: number };

export function PileDialog(props: Props & { pile: Pile | null; onClose: () => void }) {
  const dialog = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    if (props.pile && !dialog.current?.open) dialog.current?.showModal();
  }, [props.pile]);
  return (
    <dialog
      ref={dialog}
      className="pile-dialog"
      closedby="any"
      aria-labelledby="pile-title"
      onClose={props.onClose}
    >
      {props.pile && (
        <PileTabs
          key={props.pile.title}
          {...props}
          pile={props.pile}
          onShow={(place, code) => {
            dialog.current?.close();
            if (props.onCardAt) props.onCardAt(place, code);
            else props.onCard(code);
          }}
        />
      )}
    </dialog>
  );
}

function pileTabs(props: Props): Tab[] {
  const you = props.view.you;
  const sides = [...props.view.sides].sort(
    (a, b) => Number(b.team === you) - Number(a.team === you),
  );
  return sides.flatMap((side) => {
    const mine = side.team === you;
    const name = props.names[side.team] ?? "Duelista";
    const tab = (short: string, title: string, cards: HandCard[], location: number): Tab => ({
      key: `${side.team}-${location}`,
      short,
      title,
      team: side.team,
      location,
      cards: cards
        .map((card, index) => ({ card, place: `${side.team}-${location}-${index}` }))
        .reverse(),
    });
    const tabs = [
      tab("Cemitério", mine ? "Seu cemitério" : `Cemitério de ${name}`, side.grave, 16),
      tab("Banidas", mine ? "Suas cartas banidas" : `Cartas banidas de ${name}`, side.banished, 32),
    ];
    if (side.extra_cards) tabs.push(tab("Extra", "Seu Extra", side.extra_cards, 64));
    if (side.extra_up) tabs.push(tab("Extra", `Extra à vista de ${name}`, side.extra_up, 64));
    return tabs;
  });
}

function PileTabs(props: Props & { pile: Pile; onShow: (place: string, code: number) => void }) {
  const tabs = pileTabs(props);
  const [chosen, setChosen] = useState(
    () => tabs.find((tab) => tab.title === props.pile.title)?.key,
  );
  const current = tabs.find((tab) => tab.key === chosen) ?? props.pile;
  const notes = pileNotes(props.view.events ?? [], props.view.turn);
  const you = props.view.you;
  return (
    <>
      <h2 id="pile-title">
        {current.title} ({current.cards.length})
      </h2>
      {chosen && (
        <div className="pile-tabs">
          {[you, 1 - you].map((team) => (
            <div
              key={team}
              role="group"
              className="pile-tab-group"
              aria-label={
                team === you ? "Suas pilhas" : `Pilhas de ${props.names[team] ?? "Duelista"}`
              }
            >
              <span className="pile-tab-owner" aria-hidden="true">
                {team === you ? "Você" : props.names[team]}
              </span>
              {tabs
                .filter((tab) => tab.team === team)
                .map((tab) => (
                  <button
                    key={tab.key}
                    type="button"
                    className="secondary"
                    aria-pressed={tab.key === chosen}
                    onClick={() => setChosen(tab.key)}
                  >
                    {tab.short} {tab.cards.length}
                  </button>
                ))}
            </div>
          ))}
        </div>
      )}
      {current.cards.length === 0 ? (
        <p>Nenhuma carta.</p>
      ) : (
        <ul className="pile-list">
          {current.cards.map(({ card, place }) => {
            const [team, location] = place.split("-").map(Number);
            const note = card.up
              ? "com a face para cima"
              : notes.get(pileKey(team ?? 0, location ?? 0, card.code ?? 0));
            return (
              <li
                key={place}
                data-actionable={props.actionable?.has(place) || undefined}
                data-target={targetPlaces(props.chain).has(place) || undefined}
              >
                <PileCard
                  {...props}
                  card={card}
                  note={note}
                  onShow={(code) => props.onShow(place, code)}
                />
              </li>
            );
          })}
        </ul>
      )}
      <form method="dialog">
        <button type="submit" autoFocus>
          Fechar
        </button>
      </form>
    </>
  );
}

function PileCard(
  props: Props & { card: HandCard; note?: string; onShow: (code: number) => void },
) {
  const code = props.card.code;
  if (!code) return <span className="pile-card">Carta virada para baixo</span>;
  const data = props.cards.get(code);
  return (
    <button type="button" className="pile-card" onClick={() => props.onShow(code)}>
      <CardImage card={data} size="p" width={28} height={41} />
      <span className="pile-text">
        {data ? displayName(data, props.language) : `Carta ${code}`}
        {props.note && <span className="pile-note">{props.note}</span>}
      </span>
    </button>
  );
}
