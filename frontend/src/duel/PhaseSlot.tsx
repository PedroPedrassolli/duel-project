import { CardImage } from "../catalog/CardImage.tsx";
import { displayName } from "../catalog/cards.ts";
import type { ChainLink } from "./api.ts";
import type { Props } from "./boardTypes.ts";
import { CombatNote } from "./CombatNote.tsx";
import { PHASES } from "./phases.ts";

export function PhaseSlot(props: Props) {
  const { view } = props;
  const note = props.phases === false && !props.chain?.length ? props.playNote : undefined;
  return (
    <div className="phase-slot">
      {note && <p className="play-note">{note}</p>}
      {props.combat && !props.chain?.length && <CombatNote {...props} combat={props.combat} />}
      {props.chain && props.chain.length > 0 ? (
        <ChainStrip {...props} chain={props.chain} />
      ) : props.finished || props.phases === false ? null : (
        <ol className="phase-list" aria-label="Fases do turno">
          {PHASES.map(([key, label]) => (
            <li key={key} aria-current={view.phase === key ? "step" : undefined}>
              {label}
            </li>
          ))}
        </ol>
      )}
    </div>
  );
}

function ChainStrip(props: Props & { chain: ChainLink[] }) {
  return (
    <ol className="chain-strip" aria-label={`Corrente com ${props.chain.length} elos`}>
      {props.chain.map((link) => {
        const data = props.cards.get(link.code);
        const name = data ? displayName(data, props.language) : `Carta ${link.code}`;
        return (
          <li key={link.link} className={link.negated ? "negated" : undefined}>
            <button
              type="button"
              aria-label={`Elo ${link.link}: ${name}${link.negated ? ", negado" : ""}`}
              onClick={() => props.onCard(link.code)}
            >
              <span className="chain-number" aria-hidden="true">
                {link.link}
              </span>
              <CardImage card={data} size="p" width={28} height={41} />
            </button>
          </li>
        );
      })}
    </ol>
  );
}
