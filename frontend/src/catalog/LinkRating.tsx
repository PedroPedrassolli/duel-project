import { arrowsText } from "../duel/linkArrows.ts";
import type { CardSummary } from "./api.ts";
import { LinkCompass } from "./LinkCompass.tsx";

export function LinkRating({ card }: { card: Pick<CardSummary, "link" | "arrows"> }) {
  return (
    <span className="link-rating">
      Link {card.link} <LinkCompass arrows={card.arrows} />
      <span className="visually-hidden">setas para {arrowsText(card.arrows)}</span>
    </span>
  );
}
