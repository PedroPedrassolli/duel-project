import { useState } from "react";
import { announceOptions } from "./announce.ts";
import type { PromptProps } from "./promptParts.ts";
import { Choice } from "./Choice.tsx";

export function BitsChoice(props: PromptProps) {
  const { prompt, onAnswer } = props;
  const options = announceOptions(prompt);
  const count = Number(prompt.count);
  const [mask, setMask] = useState(0);
  if (count === 1) {
    return (
      <p className="actions">
        {options.map(({ bit, label }) => (
          <Choice key={bit} label={label} onClick={() => onAnswer({ mask: bit })} />
        ))}
      </p>
    );
  }
  const chosen = options.filter(({ bit }) => (mask & bit) !== 0).length;
  return (
    <>
      <ul className="picks">
        {options.map(({ bit, label }) => (
          <li key={bit}>
            <label>
              <input
                type="checkbox"
                checked={(mask & bit) !== 0}
                onChange={() => setMask((current) => current ^ bit)}
              />
              {label}
            </label>
          </li>
        ))}
      </ul>
      <p className="pick-count" aria-live="polite">
        Escolhidos: {chosen} de {count}
      </p>
      <p className="actions">
        <Choice label="Confirmar" disabled={chosen !== count} onClick={() => onAnswer({ mask })} />
      </p>
    </>
  );
}
