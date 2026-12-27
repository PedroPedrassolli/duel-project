import { useState } from "react";
import type { CardSummary } from "../catalog/api.ts";
import { displayName, hasName, type Language } from "../catalog/cards.ts";
import { count } from "../format.ts";
import { usePage } from "../usePage.ts";
import { CardTile } from "../catalog/CardTile.tsx";

type Props = {
  cards: Map<number, CardSummary>;
  owned: Map<number, number>;
  language: Language;
  onPick: (card: CardSummary) => void;
};

export function CardPicker({ cards, owned, language, onPick }: Props) {
  const [typed, setTyped] = useState("");
  const page = usePage(24);
  const found = [...owned.keys()]
    .flatMap((id) => cards.get(id) ?? [])
    .filter((card) => card.banlist !== "forbidden" && hasName(card, typed))
    .sort((a, b) => displayName(a, language).localeCompare(displayName(b, language), "pt-BR"));
  return (
    <div className="card-picker">
      <p className="hint">
        Escolha uma carta sua. O jogo monta o resto com as cartas da sua coleção que combinam com
        ela.
      </p>
      <div className="form-field">
        <label htmlFor="build-search">Nome da carta</label>
        <input
          id="build-search"
          type="search"
          value={typed}
          autoComplete="off"
          onChange={(event) => {
            setTyped(event.target.value);
            page.reset();
          }}
        />
      </div>
      <p role="status">{count(found.length, "carta", "cartas")}</p>
      <ul className="deck-grid" aria-label="Suas cartas">
        {found.slice(0, page.limit).map((card) => (
          <li key={card.id}>
            <CardTile card={card} language={language} onSelect={() => onPick(card)} />
          </li>
        ))}
      </ul>
      {found.length > page.limit && (
        <button type="button" onClick={page.more}>
          Mostrar mais
        </button>
      )}
    </div>
  );
}
