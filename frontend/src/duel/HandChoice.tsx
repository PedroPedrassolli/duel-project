import type { PromptProps } from "./promptParts.ts";
import { Choice } from "./Choice.tsx";

const HANDS: [number, string][] = [
  [2, "Pedra"],
  [3, "Papel"],
  [1, "Tesoura"],
];

export function HandChoice(props: PromptProps) {
  return (
    <p className="actions">
      {HANDS.map(([hand, label]) => (
        <Choice key={hand} label={label} onClick={() => props.onAnswer({ hand })} />
      ))}
    </p>
  );
}
