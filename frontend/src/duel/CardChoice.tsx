import { useState } from "react";
import { canConfirm, missingText, progress, sumLabel, sumMeter } from "./choices.ts";
import { type PromptProps, list, cardLabel } from "./promptParts.ts";
import { Choice } from "./Choice.tsx";
import { showCard } from "./showCard.ts";
import { PickList } from "./PickList.tsx";
import { pickIndexAt, withPick } from "./fieldPick.ts";
import { isExtraChoice, unavailableExtra } from "./extraChoice.ts";

const ATTACK_TARGET = 549;

export function CardChoice(props: PromptProps) {
  const { prompt, onAnswer } = props;
  const cards = list(prompt, "cards");
  const [chosen, setChosen] = useState<number[]>([]);
  const single = prompt.type !== "select_sum" && Number(prompt.max) === 1;
  const [seenPick, setSeenPick] = useState(props.picked);
  if (props.picked !== seenPick) {
    setSeenPick(props.picked);
    if (props.picked) setChosen(withPick(chosen, pickIndexAt(prompt, props.picked.place), single));
  }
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
  const fromExtra = isExtraChoice(cards);
  const must = list(prompt, "must");
  const meter = sumMeter(prompt, chosen);
  const previews =
    Number(prompt.hint) === ATTACK_TARGET && props.combat
      ? cards.flatMap((card) => {
          const text = props.combat?.(card);
          return text ? [{ card, text }] : [];
        })
      : [];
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
        detail={
          prompt.type === "select_sum" ? sumLabel : fromExtra ? (card) => card.materials : undefined
        }
        unavailable={fromExtra ? unavailableExtra(props.extra ?? [], cards) : undefined}
        onPick={pick}
      />
      {previews.length > 0 && (
        <ul className="combat-preview" aria-label="Prévia do combate">
          {previews.map(({ card, text }) => (
            <li key={`${card.controller}-${card.sequence}`}>
              <strong>{cardLabel(card, props)}</strong> {text}
            </li>
          ))}
        </ul>
      )}
      {!single && (
        <p className="pick-count" aria-live="polite">
          {progress(prompt, chosen)}
        </p>
      )}
      {meter && (
        <progress
          className="sum-bar"
          aria-hidden="true"
          value={Math.min(meter.value, meter.target)}
          max={meter.target}
          data-over={meter.value > meter.target || undefined}
        />
      )}
      <p className="actions">
        <Choice
          label="Confirmar"
          detail={missingText(prompt, chosen)}
          disabled={!canConfirm(prompt, chosen)}
          onClick={() => onAnswer({ indexes: chosen })}
        />
        {cancel}
      </p>
    </>
  );
}
