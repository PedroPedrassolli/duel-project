import type { CardSummary } from "../catalog/api.ts";
import { type Language, displayName } from "../catalog/cards.ts";
import { CardTile } from "../catalog/CardTile.tsx";
import { dragRow } from "./drag.ts";
import {
  type Section,
  type DeckRow,
  type DeckEdit,
  SECTIONS,
  deckOrder,
  sectionCount,
  typeCounts,
  sectionFull,
  groupStarts,
  addBlocked,
} from "./deck.ts";
import { Destiny } from "./Destiny.tsx";

type SectionProps = {
  section: Section;
  rows: DeckRow[];
  cards: Map<number, CardSummary>;
  language: Language;
  selected: number;
  onSelect: (cardId: number) => void;
  onEdit: (edit: DeckEdit) => void;
};

export function DeckSection(props: SectionProps) {
  const { section, rows, cards } = props;
  const { title } = SECTIONS[section];
  const list = deckOrder(
    rows.filter((row) => row.section === section),
    cards,
    props.language,
  );
  const starts = groupStarts(list, cards);
  return (
    <section aria-labelledby={`${section}-title`} className="deck-section">
      <div className="section-head">
        <h3 id={`${section}-title`}>
          {title} <span className="count">{sectionCount(rows, section)}</span>
        </h3>
        {section === "main" && <TypeCounts counts={typeCounts(rows, cards, section)} />}
      </div>
      {sectionFull(rows, section) && (
        <p className="hint">{title} cheio: tire uma carta para pôr outra.</p>
      )}
      {list.length === 0 ? (
        <p className="muted">
          {section === "main"
            ? "Nenhuma carta ainda: ponha as do baú."
            : "Nenhuma carta de Fusão ou Sincro."}
        </p>
      ) : (
        <ul className="card-grid deck-grid" aria-label={title}>
          {list.map((row) => (
            <DeckCard key={row.card_id} row={row} groupStart={starts.has(row.card_id)} {...props} />
          ))}
        </ul>
      )}
    </section>
  );
}

const TYPES = [
  { type: "Monster", one: "monstro", many: "monstros", frame: "effect" },
  { type: "Spell", one: "magia", many: "magias", frame: "spell" },
  { type: "Trap", one: "armadilha", many: "armadilhas", frame: "trap" },
] as const;

function TypeCounts({ counts }: { counts: ReturnType<typeof typeCounts> }) {
  return (
    <ul className="type-counts" aria-label="Monstros, magias e armadilhas">
      {TYPES.map(({ type, one, many, frame }) => (
        <li key={type} className={`frame-${frame}`}>
          {counts[type]} {counts[type] === 1 ? one : many}
        </li>
      ))}
    </ul>
  );
}

function DeckCard({
  row,
  groupStart,
  ...props
}: SectionProps & { row: DeckRow; groupStart: boolean }) {
  const card = props.cards.get(row.card_id);
  const name = card ? displayName(card, props.language) : `Carta ${row.card_id}`;
  const blocked = addBlocked(props.rows, row.card_id, row.section);
  const reasonId = `deck-reason-${row.section}-${row.card_id}`;
  const change = (type: "add" | "remove") =>
    props.onEdit({ type, cardId: row.card_id, section: row.section });
  return (
    <li
      className={groupStart ? "deck-card group-start" : "deck-card"}
      draggable
      onDragStart={(event) => dragRow(event, row.card_id, row.section)}
    >
      {card ? (
        <CardTile
          card={card}
          language={props.language}
          selected={props.selected === row.card_id}
          onSelect={() => props.onSelect(row.card_id)}
        >
          <span className="badge copies">
            <span aria-hidden="true">×{row.quantity}</span>
            <span className="visually-hidden">{` ${row.quantity} ${row.quantity === 1 ? "cópia" : "cópias"}`}</span>
          </span>
        </CardTile>
      ) : (
        <span className="tile-name">{name}</span>
      )}
      <span className="stepper">
        <button
          type="button"
          aria-label={`Tirar uma cópia de ${name}`}
          onClick={() => change("remove")}
        >
          −
        </button>
        <button
          type="button"
          aria-label={`Pôr mais uma cópia de ${name}`}
          disabled={Boolean(blocked)}
          aria-describedby={blocked ? reasonId : undefined}
          onClick={() => change("add")}
        >
          +
        </button>
      </span>
      {blocked && (
        <span id={reasonId} className="visually-hidden">
          {blocked}
        </span>
      )}
      {row.section === "main" && (
        <Destiny
          checked={row.destiny}
          onChange={() => props.onEdit({ type: "destiny", cardId: row.card_id })}
        />
      )}
    </li>
  );
}
