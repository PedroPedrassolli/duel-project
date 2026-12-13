import { CardImage } from "../catalog/CardImage.tsx";
import type { CardSummary } from "../catalog/api.ts";
import type { PromptCard } from "./promptParts.ts";

export function CardThumb(props: { card: PromptCard; cards: Map<number, CardSummary> }) {
  if (props.card.code === 0) return <span className="pick-thumb back" aria-hidden="true" />;
  return (
    <CardImage
      card={props.cards.get(props.card.code)}
      size="p"
      width={28}
      height={41}
      className="pick-thumb"
    />
  );
}
