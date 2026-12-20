import type { CardSummary } from "../catalog/api.ts";
import { CardImage } from "../catalog/CardImage.tsx";
import { IMAGE_WIDTHS } from "../catalog/cards.ts";
import {
  type DeckRow,
  type DeckEdit,
  SECTIONS,
  addBlocked,
  cardFacts,
  copies,
  goesToExtra,
} from "./deck.ts";
import { Destiny } from "./Destiny.tsx";

type Props = {
  cardId: number;
  card?: CardSummary;
  name: string;
  rows: DeckRow[];
  owned: number;
  onEdit: (edit: DeckEdit) => void;
  onRead: () => void;
  onClose: () => void;
};

export function DeckCardPanel({ cardId, card, name, rows, owned, onEdit, onRead, onClose }: Props) {
  const section =
    rows.find((item) => item.card_id === cardId)?.section ??
    (card && goesToExtra(card) ? "extra" : "main");
  const row = rows.find((item) => item.card_id === cardId && item.section === section);
  const blocked = card ? addBlocked(rows, cardId, section) : "Carta fora do catálogo.";
  return (
    <section className="deck-card-panel" aria-labelledby="deck-card-title">
      {card && <CardImage card={card} size="m" width={IMAGE_WIDTHS.m} height={391} lazy={false} />}
      <div className="deck-card-body">
        <h2 id="deck-card-title">{name}</h2>
        <p className="deck-card-facts">
          {card && `${cardFacts(card)}. `}
          Você tem {owned}. No deck: {copies(rows, cardId)}.
        </p>
        <p className="deck-card-buttons">
          <button
            type="button"
            className="secondary"
            disabled={Boolean(blocked)}
            aria-describedby={blocked ? "deck-card-reason" : undefined}
            onClick={() => onEdit({ type: "add", cardId, section })}
          >
            {row ? "Pôr mais uma" : `Pôr no ${SECTIONS[section].title}`}
          </button>
          {row && (
            <button
              type="button"
              className="secondary"
              onClick={() => onEdit({ type: "remove", cardId, section })}
            >
              Tirar uma
            </button>
          )}
          {card && (
            <button type="button" className="secondary" onClick={onRead}>
              Ler a carta
            </button>
          )}
        </p>
        {blocked && (
          <p id="deck-card-reason" className="hint">
            {blocked}
          </p>
        )}
        {row && section === "main" && (
          <Destiny checked={row.destiny} onChange={() => onEdit({ type: "destiny", cardId })} />
        )}
      </div>
      <button
        type="button"
        className="secondary deck-card-close"
        aria-label="Fechar"
        onClick={onClose}
      >
        ×
      </button>
    </section>
  );
}
