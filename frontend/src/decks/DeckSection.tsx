import type { CardSummary } from "../catalog/api.ts";
import { type Language, displayName } from "../catalog/cards.ts";
import { CardTile } from "../catalog/CardTile.tsx";
import { dragRow } from "./drag.ts";
import {
  type Section,
  type DeckRow,
  type DeckGroup,
  SECTIONS,
  deckOrder,
  extraGroups,
  groupCount,
  sectionFull,
  typeGroups,
} from "./deck.ts";

type SectionProps = {
  section: Section;
  rows: DeckRow[];
  cards: Map<number, CardSummary>;
  language: Language;
  selected: number;
  onSelect: (cardId: number) => void;
  editable?: boolean;
};

export function DeckSection(props: SectionProps) {
  const { section, rows, cards } = props;
  const { title } = SECTIONS[section];
  const list = deckOrder(
    rows.filter((row) => row.section === section),
    cards,
    props.language,
  );
  const groups: DeckGroup[] =
    section === "main" ? typeGroups(list, cards) : extraGroups(list, cards);
  return (
    <div className="deck-section">
      {props.editable && sectionFull(rows, section) && (
        <p className="hint">{title} cheio: tire uma carta para pôr outra.</p>
      )}
      {props.editable && section === "main" && list.length === 0 && (
        <p className="muted">Nenhuma carta no Main Deck ainda: ponha as do baú.</p>
      )}
      {groups.map((group) => (
        <Group key={group.type} group={group} {...props} />
      ))}
    </div>
  );
}

function Group({ group, ...props }: SectionProps & { group: DeckGroup }) {
  const id = `deck-group-${group.type.toLowerCase()}`;
  return (
    <div className={`deck-group frame-${group.frame}`}>
      <h3 id={id} className="deck-group-title">
        {group.title} <span className="count">{groupCount(group)}</span>
      </h3>
      {group.rows.length === 0 ? (
        <p className="muted">Nenhuma carta no Extra Deck.</p>
      ) : (
        <ul className="deck-grid" aria-labelledby={id}>
          {group.rows.map((row) => (
            <DeckCard key={row.card_id} row={row} {...props} />
          ))}
        </ul>
      )}
    </div>
  );
}

function DeckCard({ row, ...props }: SectionProps & { row: DeckRow }) {
  const card = props.cards.get(row.card_id);
  const name = card ? displayName(card, props.language) : `Carta ${row.card_id}`;
  const marks = (
    <>
      <span className="badge qty" aria-hidden="true">
        {row.quantity}
      </span>
      {row.destiny && (
        <span className="badge destiny-mark" aria-hidden="true">
          D
        </span>
      )}
      <span className="visually-hidden">
        {`(${row.quantity} ${row.quantity === 1 ? "cópia" : "cópias"}${row.destiny ? ", Destiny" : ""})`}
      </span>
    </>
  );
  return (
    <li
      className="deck-card"
      draggable={props.editable}
      onDragStart={(event) => dragRow(event, row.card_id, row.section)}
    >
      {card ? (
        <CardTile
          card={card}
          language={props.language}
          selected={props.selected === row.card_id}
          onSelect={() => props.onSelect(row.card_id)}
        >
          {marks}
        </CardTile>
      ) : (
        <button
          type="button"
          className="card-tile unknown-card"
          aria-current={props.selected === row.card_id || undefined}
          onClick={() => props.onSelect(row.card_id)}
        >
          <span className="tile-art">
            <span className="tile-name">{name}</span>
            <span className="tile-marks">{marks}</span>
          </span>
        </button>
      )}
    </li>
  );
}
