import type { CardSummary } from "../catalog/api.ts";
import { type DeckRow, type DeckEdit, goesToExtra, addBlocked, copies, SECTIONS } from "./deck.ts";
import { Destiny } from "./Destiny.tsx";

type ActionsProps = {
  card: CardSummary;
  rows: DeckRow[];
  owned: number;
  onEdit: (edit: DeckEdit) => void;
};

export function CardActions({ card, rows, owned, onEdit }: ActionsProps) {
  const section = goesToExtra(card) ? "extra" : "main";
  const row = rows.find((item) => item.card_id === card.id && item.section === section);
  const blocked = addBlocked(rows, card.id, section);
  return (
    <div className="card-deck-actions">
      <p className="card-deck-actions-head">
        <span>
          Você tem {owned}. No deck: {copies(rows, card.id)}.
        </span>
        {row && section === "main" && (
          <Destiny
            checked={row.destiny}
            onChange={() => onEdit({ type: "destiny", cardId: card.id })}
          />
        )}
      </p>
      <p className="actions">
        <button
          type="button"
          className="cta"
          disabled={Boolean(blocked)}
          aria-describedby={blocked ? "card-actions-reason" : undefined}
          onClick={() => onEdit({ type: "add", cardId: card.id, section })}
        >
          Pôr no {SECTIONS[section].title}
        </button>
        {row && (
          <button
            type="button"
            onClick={() => onEdit({ type: "remove", cardId: card.id, section })}
          >
            Tirar uma cópia
          </button>
        )}
      </p>
      {blocked && (
        <p id="card-actions-reason" className="hint">
          {blocked}
        </p>
      )}
    </div>
  );
}
