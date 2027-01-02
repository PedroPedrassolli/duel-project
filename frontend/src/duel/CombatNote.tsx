import { displayName } from "../catalog/cards.ts";
import type { Props } from "./boardTypes.ts";
import type { CombatSummary } from "./combatSummary.ts";
import { describe } from "./log.ts";

export function CombatNote(props: Props & { combat: CombatSummary }) {
  const { combat } = props;
  const name = (code: number) => {
    const data = props.cards.get(code);
    return data ? displayName(data, props.language) : `Carta ${code}`;
  };
  const who = (team: number) =>
    team === props.view.you ? "Você" : (props.names[team] ?? "Duelista");
  return (
    <p className="combat-note">
      {name(combat.attacker)} atacou {combat.target === null ? "diretamente" : name(combat.target)}.
      {combat.destroyed.map((code, index) => (
        <span key={index}>
          {" "}
          A carta <s>{name(code)}</s> foi destruída.
        </span>
      ))}
      {combat.survived && <> {describe(combat.survived, { ...props, you: props.view.you })}</>}
      {combat.damage.map((hit, index) => (
        <span key={index}>
          {" "}
          {who(hit.team)} perdeu {hit.amount.toLocaleString("pt-BR")} PV.
        </span>
      ))}
    </p>
  );
}
