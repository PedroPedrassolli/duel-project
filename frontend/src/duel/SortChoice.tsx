import { useState } from "react";
import { sortOrder } from "./choices.ts";
import { type PromptProps, list, cardLabel } from "./promptParts.ts";
import { Choice } from "./Choice.tsx";
import { showCard } from "./showCard.ts";

export function SortChoice(props: PromptProps) {
  const { prompt, onAnswer } = props;
  const cards = list(prompt, "cards");
  const [taps, setTaps] = useState<number[]>([]);
  return (
    <>
      <p>
        {prompt.type === "sort_chain"
          ? "Toque nos efeitos na ordem em que entram na corrente."
          : "Toque nas cartas na ordem: a primeira fica em cima."}
      </p>
      <p className="actions">
        {cards.map((card, index) => {
          const position = taps.indexOf(index);
          return (
            <Choice
              key={index}
              label={`${position >= 0 ? `${position + 1}º: ` : ""}${cardLabel(card, props)}`}
              disabled={position >= 0}
              onClick={() => {
                setTaps([...taps, index]);
                showCard(props, card);
              }}
            />
          );
        })}
      </p>
      <p className="actions">
        <Choice
          label="Confirmar"
          disabled={taps.length < cards.length}
          onClick={() => onAnswer({ order: sortOrder(taps, cards.length) })}
        />
        {taps.length > 0 && <Choice label="Recomeçar" onClick={() => setTaps([])} />}
        <Choice label="Deixar como está" onClick={() => onAnswer({})} />
      </p>
    </>
  );
}
