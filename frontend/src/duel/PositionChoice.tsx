import { CardImage } from "../catalog/CardImage.tsx";
import type { PromptProps } from "./promptParts.ts";

const POSITIONS: [number, string][] = [
  [0x1, "Ataque, com a face para cima"],
  [0x2, "Ataque, com a face para baixo"],
  [0x4, "Defesa, com a face para cima"],
  [0x8, "Defesa, com a face para baixo"],
];

const FACE_DOWN = 0x2 | 0x8;
const DEFENSE = 0x4 | 0x8;

export function PositionChoice(props: PromptProps) {
  const { prompt } = props;
  const card = props.cards.get(Number(prompt.code));
  const allowed = POSITIONS.filter(([bit]) => (Number(prompt.positions) & bit) !== 0);
  return (
    <ul className="position-choices">
      {allowed.map(([position, label]) => (
        <li key={position}>
          <button
            type="button"
            className="position-choice"
            disabled={props.pending}
            onClick={() => props.onAnswer({ position })}
          >
            <span
              className={(position & DEFENSE) !== 0 ? "position-card defense" : "position-card"}
              aria-hidden="true"
            >
              {(position & FACE_DOWN) !== 0 ? (
                <span className="position-back" />
              ) : (
                <CardImage card={card} size="p" width={56} height={82} />
              )}
            </span>
            {label}
          </button>
        </li>
      ))}
    </ul>
  );
}
