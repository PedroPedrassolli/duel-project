import { useState } from "react";
import { displayName } from "../catalog/cards.ts";
import { searchCards } from "./announce.ts";
import type { PromptProps } from "./promptParts.ts";
import { Choice } from "./Choice.tsx";

export function CardNameChoice(props: PromptProps) {
  const [query, setQuery] = useState("");
  const found = searchCards(props.cards.values(), query, props.language);
  return (
    <>
      <p>
        <label>
          Nome da carta{" "}
          <input type="search" value={query} onChange={(event) => setQuery(event.target.value)} />
        </label>
      </p>
      <p className="actions">
        {found.map((card) => (
          <Choice
            key={card.id}
            label={displayName(card, props.language)}
            onClick={() => props.onAnswer({ code: card.code })}
          />
        ))}
      </p>
      {query.trim().length >= 2 && found.length === 0 && (
        <p className="pick-count">Nenhuma carta com esse nome.</p>
      )}
    </>
  );
}
