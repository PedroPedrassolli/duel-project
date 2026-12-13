import { useState } from "react";
import { progress, canConfirm } from "./choices.ts";
import { type PromptProps, list, cardLabel } from "./promptParts.ts";
import { Choice } from "./Choice.tsx";
import { showCard } from "./showCard.ts";
import { PickList } from "./PickList.tsx";

export function CardChoice(props: PromptProps) {
  const { prompt, onAnswer } = props;
  const cards = list(prompt, "cards");
  const [chosen, setChosen] = useState<number[]>([]);
  const single = prompt.type !== "select_sum" && Number(prompt.max) === 1;
  const cancel = Boolean(prompt.cancelable) && (
    <Choice label="Cancelar" onClick={() => onAnswer({ cancel: true })} />
  );

  const pick = (index: number) => {
    const marking = !chosen.includes(index);
    setChosen((current) =>
      single ? [index] : marking ? [...current, index] : current.filter((item) => item !== index),
    );
    if (marking) showCard(props, cards[index]);
  };
  const must = list(prompt, "must");
  return (
    <>
      {must.length > 0 && (
        <p>Já entram: {must.map((card) => cardLabel(card, props)).join(", ")}.</p>
      )}
      <PickList
        {...props}
        items={cards}
        chosen={chosen}
        type={single ? "radio" : "checkbox"}
        onPick={pick}
      />
      {!single && (
        <p className="pick-count" aria-live="polite">
          {progress(prompt, chosen)}
        </p>
      )}
      <p className="actions">
        <Choice
          label="Confirmar"
          disabled={!canConfirm(prompt, chosen)}
          onClick={() => onAnswer({ indexes: chosen })}
        />
        {cancel}
      </p>
    </>
  );
}
