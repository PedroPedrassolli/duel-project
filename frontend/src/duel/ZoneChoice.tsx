import { useState } from "react";
import { freeZones } from "./announce.ts";
import type { PromptProps } from "./promptParts.ts";
import { Choice } from "./Choice.tsx";
import { suggestedZone } from "./zonePick.ts";

export function ZoneChoice(props: PromptProps) {
  const { prompt, onAnswer } = props;
  const zones = freeZones(prompt);
  const suggested = suggestedZone(prompt, zones);
  const count = Number(prompt.count);
  const [chosen, setChosen] = useState<number[]>([]);
  const send = (indexes: number[]) =>
    onAnswer({
      places: indexes.flatMap((index) => {
        const zone = zones[index];
        return zone ? [zone.player, zone.location, zone.sequence] : [];
      }),
    });

  if (count === 1) {
    return (
      <p className="actions">
        {zones.map((zone, index) => (
          <Choice
            key={index}
            label={zone.label}
            detail={zone === suggested ? "sugerida" : null}
            onClick={() => send([index])}
          />
        ))}
      </p>
    );
  }
  const toggle = (index: number) =>
    setChosen((current) =>
      current.includes(index) ? current.filter((item) => item !== index) : [...current, index],
    );
  return (
    <>
      <ul className="picks">
        {zones.map((zone, index) => (
          <li key={index}>
            <label>
              <input
                type="checkbox"
                checked={chosen.includes(index)}
                onChange={() => toggle(index)}
              />
              {zone.label}
            </label>
          </li>
        ))}
      </ul>
      <p className="pick-count" aria-live="polite">
        Zonas: {chosen.length} de {count}
      </p>
      <p className="actions">
        <Choice label="Confirmar" disabled={chosen.length !== count} onClick={() => send(chosen)} />
      </p>
    </>
  );
}
