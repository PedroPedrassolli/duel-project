import { displayName } from "../catalog/cards.ts";
import type { ChainLink } from "./api.ts";
import type { SideProps } from "./side.ts";

export function ChainStack(props: SideProps & { chain: ChainLink[] }) {
  if (props.chain.length === 0) return null;
  const owner = (team: number) =>
    team === props.you ? "sua" : `de ${props.names[team] ?? "Duelista"}`;
  return (
    <section className="chain-stack" aria-labelledby="chain-title">
      <h2 id="chain-title">Corrente</h2>
      <ol reversed>
        {[...props.chain].reverse().map((link) => {
          const card = props.cards.get(link.code);
          return (
            <li key={link.link} value={link.link} className={link.negated ? "negated" : undefined}>
              <strong>{card ? displayName(card, props.language) : `Carta ${link.code}`}</strong>,{" "}
              {owner(link.controller)}
              {link.negated && <span className="tag">negado</span>}
              {link.text && <span className="choice-detail">{link.text}</span>}
            </li>
          );
        })}
      </ol>
    </section>
  );
}
