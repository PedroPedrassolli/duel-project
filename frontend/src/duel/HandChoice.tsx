import type { PromptProps } from "./promptParts.ts";
import { Portrait } from "./Portrait.tsx";

const HANDS: [number, string, string][] = [
  [2, "Pedra", "✊"],
  [3, "Papel", "✋"],
  [1, "Tesoura", "✌️"],
];

export function HandChoice(props: PromptProps) {
  const names = props.names ?? [];
  const duelist = (team: number) => names[team] ?? "Duelista";
  const opponent = 1 - props.you;
  return (
    <>
      <div className="rps-versus" aria-hidden="true">
        <span className="rps-duelist">
          <Portrait name={duelist(props.you)} avatar={props.portraits?.get(props.you)} />
          Você
        </span>
        <span className="rps-x">×</span>
        <span className="rps-duelist">
          <Portrait name={duelist(opponent)} avatar={props.portraits?.get(opponent)} />
          {duelist(opponent)}
        </span>
      </div>
      <p className="actions rps-hands">
        {HANDS.map(([hand, label, icon]) => (
          <button key={hand} type="button" onClick={() => props.onAnswer({ hand })}>
            <span className="rps-icon" aria-hidden="true">
              {icon}
            </span>
            {label}
          </button>
        ))}
      </p>
    </>
  );
}
