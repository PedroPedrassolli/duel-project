import { useState } from "react";
import type { CardSummary } from "../catalog/api.ts";
import { displayName, type Language } from "../catalog/cards.ts";
import { CardTile } from "../catalog/CardTile.tsx";
import { type DeckRow, drawHand } from "./deck.ts";

type Props = {
  rows: DeckRow[];
  cards: Map<number, CardSummary>;
  language: Language;
};

export function TestHand({ rows, cards, language }: Props) {
  const [hand, setHand] = useState(() => drawHand(rows));
  const [round, setRound] = useState(1);
  const names = hand.map((cardId) => {
    const card = cards.get(cardId);
    return card ? displayName(card, language) : `Carta ${cardId}`;
  });
  return (
    <div className="test-hand">
      <p className="hint">
        Cinco cartas tiradas do Main Deck embaralhado, como no começo do duelo.
      </p>
      <ul className="test-hand-cards" aria-label={`Mão ${round}`}>
        {hand.map((cardId, index) => {
          const card = cards.get(cardId);
          return (
            <li key={`${round}-${index}`}>
              {card ? (
                <CardTile card={card} language={language} />
              ) : (
                <span className="tile-name">{names[index]}</span>
              )}
            </li>
          );
        })}
      </ul>
      <p role="status" className="visually-hidden">
        {`Mão ${round}: ${names.join(", ")}.`}
      </p>
      <p className="actions">
        <button
          type="button"
          className="cta"
          onClick={() => {
            setHand(drawHand(rows));
            setRound((value) => value + 1);
          }}
        >
          Sortear de novo
        </button>
      </p>
    </div>
  );
}
