import type { Mission } from "./api.ts";
import { MissionRow } from "./MissionRow.tsx";

type Props = { id: string; title: string; missions: Mission[]; hint: string };

export function MissionSection({ id, title, missions, hint }: Props) {
  return (
    <section aria-labelledby={id}>
      <h2 id={id}>{title}</h2>
      <ul className="missions">
        {missions.map((mission) => (
          <MissionRow
            key={mission.id}
            id={mission.id}
            name={mission.name}
            detail={`${mission.goal}. ${mission.reward}.`}
            progress={mission.progress}
            target={mission.target}
            done={mission.done}
            doneText={
              mission.repeats ? "Concluída nesta semana; volta na segunda-feira" : "Concluída"
            }
          />
        ))}
      </ul>
      <p className="hint">{hint}</p>
    </section>
  );
}
