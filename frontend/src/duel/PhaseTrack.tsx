import type { Props } from "./boardTypes.ts";
import { CombatNote } from "./CombatNote.tsx";
import { PhaseSlot } from "./PhaseSlot.tsx";

export function PhaseTrack(props: Props & { slot?: boolean }) {
  const { view } = props;
  const column = view.links && props.track === false;
  return (
    <div className="phase-track">
      <p>
        {props.finished
          ? `Turno ${view.turn}, duelo encerrado`
          : `Turno ${view.turn}, vez de ${props.names[view.turn_team]}`}
      </p>
      {props.slot !== false && <PhaseSlot {...props} />}
      {column && <PhaseSlot {...props} chain={undefined} combat={undefined} phases />}
      {props.center}
      {column && props.combat && <CombatNote {...props} combat={props.combat} />}
    </div>
  );
}
