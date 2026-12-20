import { useState } from "react";
import { displayName } from "../catalog/cards.ts";
import { matchParts, searchCards } from "./announce.ts";
import type { PromptProps } from "./promptParts.ts";

export function CardNameChoice(props: PromptProps) {
  const [query, setQuery] = useState("");
  const found = searchCards(props.cards.values(), query, props.language, props.shown);
  return (
    <>
      <p>
        <label>
          Nome da carta{" "}
          <input type="search" value={query} onChange={(event) => setQuery(event.target.value)} />
        </label>
      </p>
      <p className="actions card-name-results">
        {found.map((card) => {
          const label = displayName(card, props.language);
          const parts = matchParts(label, query);
          const seen = card.code !== undefined && props.shown?.has(card.code);
          return (
            <button key={card.id} type="button" onClick={() => props.onAnswer({ code: card.code })}>
              {parts ? (
                <>
                  {parts[0]}
                  <mark>{parts[1]}</mark>
                  {parts[2]}
                </>
              ) : (
                label
              )}
              {seen && <span className="choice-detail">já mostrada</span>}
            </button>
          );
        })}
      </p>
      {query.trim().length >= 2 && found.length === 0 && (
        <p className="pick-count">Nenhuma carta com esse nome.</p>
      )}
    </>
  );
}
