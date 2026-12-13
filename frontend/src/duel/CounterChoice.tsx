import { useState } from "react";
import { type PromptProps, list, type PromptCard, cardLabel } from "./promptParts.ts";
import { Choice } from "./Choice.tsx";

export function CounterChoice(props: PromptProps) {
  const { prompt, onAnswer } = props;
  const cards = list(prompt, "cards") as (PromptCard & { counters: number })[];
  const count = Number(prompt.count);
  const [counts, setCounts] = useState(() => cards.map(() => 0));
  const total = counts.reduce((sum, value) => sum + value, 0);
  const update = (index: number, value: number, max: number) =>
    setCounts((current) =>
      current.map((old, item) =>
        item === index ? Math.min(max, Math.max(0, Number.isNaN(value) ? 0 : value)) : old,
      ),
    );
  return (
    <>
      <ul className="picks">
        {cards.map((card, index) => (
          <li key={index}>
            <label>
              {cardLabel(card, props)}, com {card.counters}
              <input
                type="number"
                className="counter-input"
                min={0}
                max={card.counters}
                value={counts[index]}
                onChange={(event) => update(index, event.target.valueAsNumber, card.counters)}
              />
            </label>
          </li>
        ))}
      </ul>
      <p className="pick-count" aria-live="polite">
        Marcadores: {total} de {count}
      </p>
      <p className="actions">
        <Choice label="Confirmar" disabled={total !== count} onClick={() => onAnswer({ counts })} />
      </p>
    </>
  );
}
