import { CardImage } from "./CardImage.tsx";
import type { CardSummary } from "./api.ts";

export function Thumb({ card }: { card: CardSummary }) {
  return (
    <span className="thumb">
      <CardImage card={card} size="p" width={56} height={82} lazy />
    </span>
  );
}
