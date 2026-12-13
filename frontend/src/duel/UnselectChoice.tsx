import { useState } from "react";
import { type PromptProps, list } from "./promptParts.ts";
import { Choice } from "./Choice.tsx";
import { showCard } from "./showCard.ts";
import { PickList } from "./PickList.tsx";

export function UnselectChoice(props: PromptProps) {
  const { prompt, onAnswer } = props;
  const selectable = list(prompt, "selectable");
  const unselectable = list(prompt, "unselectable");
  const cards = [...selectable, ...unselectable];
  const [chosen, setChosen] = useState<number | null>(null);
  const pick = (index: number) => {
    setChosen(index);
    showCard(props, cards[index]);
  };
  return (
    <>
      {selectable.length > 0 && (
        <PickList
          {...props}
          items={selectable}
          chosen={chosen === null ? [] : [chosen]}
          type="radio"
          onPick={pick}
        />
      )}
      {unselectable.length > 0 && (
        <>
          <p>Já escolhidas (marque para tirar):</p>
          <PickList
            {...props}
            items={unselectable}
            offset={selectable.length}
            chosen={chosen === null ? [] : [chosen]}
            type="radio"
            onPick={pick}
          />
        </>
      )}
      <p className="actions">
        <Choice
          label={chosen !== null && chosen >= selectable.length ? "Tirar" : "Confirmar"}
          disabled={chosen === null}
          onClick={() => onAnswer({ index: chosen })}
        />
        {prompt.finishable ? (
          <Choice label="Concluir" onClick={() => onAnswer({ index: -1 })} />
        ) : (
          Boolean(prompt.cancelable) && (
            <Choice label="Cancelar" onClick={() => onAnswer({ index: -1 })} />
          )
        )}
      </p>
    </>
  );
}
