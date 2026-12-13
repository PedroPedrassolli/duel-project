import type { CardSummary } from "./api.ts";
import { label, ATTRIBUTES } from "./labels.ts";

export function Stats({ card }: { card: CardSummary }) {
  if (card.card_type !== "Monster") return null;
  return (
    <span className="stats">
      <span className={`attribute attribute-${card.attribute?.toLowerCase()}`}>
        {label(ATTRIBUTES, card.attribute)}
      </span>
      <span>★ {card.level}</span>
      <span>
        ATK {card.atk ?? "?"} / DEF {card.def ?? "?"}
      </span>
    </span>
  );
}
