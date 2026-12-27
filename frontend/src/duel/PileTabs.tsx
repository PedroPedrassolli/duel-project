import { pickVerb } from "./actionable.ts";
import type { Props } from "./boardTypes.ts";
import { LitMark } from "./LitMark.tsx";
import { type Pile, pileAt, usableIn } from "./piles.ts";
import { Portrait } from "./Portrait.tsx";

type PileTabsProps = Props & { piles: Pile[]; current: Pile; onPile: (key: string) => void };

export function PileTabs(props: PileTabsProps) {
  const { current } = props;
  const you = props.view.you;
  const name = (team: number) => props.names[team] ?? "Duelista";
  const verb = pickVerb(props.view.prompt);
  const usable = (piles: Pile[]) =>
    piles.flatMap((pile) => usableIn(pile, props.actionable)).length;
  const mark = (total: number) => total > 0 && <LitMark text={`${total} para ${verb}`} />;
  return (
    <div className="pile-tabs">
      <div role="group" aria-label="De quem são as cartas" className="pile-owners">
        {[you, 1 - you].map((team) => (
          <button
            key={team}
            type="button"
            aria-pressed={team === current.team}
            data-rival={team !== you || undefined}
            onClick={() => props.onPile(pileAt(team, current.location))}
          >
            <Portrait name={name(team)} avatar={props.portraits?.get(team)} />
            <span className="pile-owner">{team === you ? "Você" : name(team)}</span>
            {mark(usable(props.piles.filter((pile) => pile.team === team)))}
          </button>
        ))}
      </div>
      <div
        role="group"
        aria-label={current.team === you ? "Suas pilhas" : `Pilhas de ${name(current.team)}`}
        className="pile-choices"
      >
        {props.piles
          .filter((pile) => pile.team === current.team)
          .map((pile) => (
            <button
              key={pile.key}
              type="button"
              aria-pressed={pile.key === current.key}
              data-empty={pile.cards.length === 0 || undefined}
              data-actionable={usable([pile]) > 0 || undefined}
              onClick={() => props.onPile(pile.key)}
            >
              <span>{pile.label} </span>
              <strong>{pile.cards.length}</strong>
              {mark(usable([pile]))}
            </button>
          ))}
      </div>
    </div>
  );
}
