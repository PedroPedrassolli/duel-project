import type { CardDetail } from "./api.ts";
import { tableRules } from "./tableRule.ts";
import { cardText, type Language, pendulumText } from "./cards.ts";

export function CardEffects(props: { card: CardDetail; language: Language; heading: "h3" | "h4" }) {
  const { card, heading: Heading } = props;
  const { text, note } = cardText(card, props.language);
  const pendulum = pendulumText(card, props.language);
  const rules = tableRules(card);
  const noEffect = card.monster_types?.includes("Normal");
  return (
    <>
      {pendulum && (
        <>
          <div className="pendulum-effect">
            <Heading className="text-title">Efeito de Pêndulo · Escala {card.scale}</Heading>
            <p className="text">{pendulum}</p>
          </div>
          <Heading className="text-title">
            {noEffect ? "Descrição do monstro, sem efeito" : "Efeito do monstro"}
          </Heading>
        </>
      )}
      <p className="text">{text}</p>
      {rules.map((rule) => (
        <p key={rule} className="muted">
          {rule}
        </p>
      ))}
      {note && <p className="muted">{note}</p>}
    </>
  );
}
