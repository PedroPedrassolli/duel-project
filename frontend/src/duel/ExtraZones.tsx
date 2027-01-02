import { useState } from "react";
import { CardImage } from "../catalog/CardImage.tsx";
import { displayName } from "../catalog/cards.ts";
import { PlainDialog } from "../PlainDialog.tsx";
import type { Props } from "./boardTypes.ts";
import { ChainStack } from "./ChainStack.tsx";
import { MonsterZone } from "./MonsterZone.tsx";
import type { Side } from "./api.ts";

export function ExtraZones(props: Props & { mine: Side; theirs: Side }) {
  const { mine, theirs } = props;
  const zone = (sequence: number) => {
    const own = mine.monsters[sequence];
    const other = theirs.monsters[11 - sequence];
    const rival = Boolean(other) && !own;
    return (
      <MonsterZone
        {...props}
        className={`extra-zone ${own ? "mine" : rival ? "theirs" : ""}`}
        place={rival ? `${theirs.team}-4-${11 - sequence}` : `${mine.team}-4-${sequence}`}
        card={own ?? other}
      />
    );
  };
  return (
    <div className="extra-row">
      <ol className="extra-zones" aria-label="Zonas de Monstros Adicionais">
        {zone(5)}
        <li className="chain-spot">
          <ChainSpot {...props} />
        </li>
        {zone(6)}
      </ol>
    </div>
  );
}

function ChainSpot(props: Props) {
  const [open, setOpen] = useState(false);
  const chain = props.chain ?? [];
  const last = chain.at(-1);
  if (!last) return null;
  const card = props.cards.get(last.code);
  const name = card ? displayName(card, props.language) : `Carta ${last.code}`;
  return (
    <>
      <button
        type="button"
        className={last.negated ? "chain-now negated" : "chain-now"}
        data-more={chain.length > 1 || undefined}
        aria-label={`Corrente com ${chain.length === 1 ? "1 elo" : `${chain.length} elos`}. Elo ${last.link}: ${name}${last.negated ? ", negado" : ""}. Ver todos`}
        onClick={() => setOpen(true)}
      >
        <CardImage card={card} size="p" width={56} height={82} />
        <span className="chain-now-count" aria-hidden="true">
          Elo {last.link}
        </span>
      </button>
      <PlainDialog
        id="chain-window-title"
        title="Corrente"
        open={open}
        onClose={() => setOpen(false)}
      >
        <ChainStack
          chain={chain}
          you={props.view.you}
          names={props.names}
          cards={props.cards}
          language={props.language}
        />
      </PlainDialog>
    </>
  );
}
