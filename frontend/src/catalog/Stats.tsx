import type { CardSummary } from "./api.ts";
import { isXyz, levelText } from "./cards.ts";
import { arrowText } from "../duel/linkArrows.ts";
import { label, ATTRIBUTES } from "./labels.ts";

export function Stats({ card }: { card: CardSummary }) {
  if (card.card_type !== "Monster") return null;
  return (
    <span className="stats">
      <span className={`attribute attribute-${card.attribute?.toLowerCase()}`}>
        {label(ATTRIBUTES, card.attribute)}
      </span>
      {card.link !== undefined ? (
        <span>
          Link {card.link} {arrowText(card.arrows)}
        </span>
      ) : (
        <span>★ {isXyz(card) ? levelText(card) : card.level}</span>
      )}
      {card.scale !== undefined && <span>◆ Escala {card.scale}</span>}
      <span>
        ATK {card.atk ?? "?"}
        {card.link === undefined && ` / DEF ${card.def ?? "?"}`}
      </span>
    </span>
  );
}
