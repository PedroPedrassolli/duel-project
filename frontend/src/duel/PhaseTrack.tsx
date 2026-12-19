import type { Props } from "./boardTypes.ts";
import { PhaseSlot } from "./PhaseSlot.tsx";

export function PhaseTrack(props: Props & { slot?: boolean }) {
  const { view } = props;
  return (
    <div className="phase-track">
      <p>
        {props.finished
          ? `Turno ${view.turn}, duelo encerrado`
          : `Turno ${view.turn}, vez de ${props.names[view.turn_team]}`}
      </p>
      {props.slot !== false && <PhaseSlot {...props} />}
      {props.center}
    </div>
  );
}
