import type { ReactNode } from "react";
import { CardImage } from "./CardImage.tsx";
import type { CardSummary } from "./api.ts";
import { type Language, frame, displayName, IMAGE_WIDTHS } from "./cards.ts";
import { label, BANLIST } from "./labels.ts";

export function CardTile({
  card,
  language,
  selected = false,
  onSelect,
  children,
  missing = false,
  priority = false,
}: {
  card: CardSummary;
  language: Language;
  selected?: boolean;
  onSelect?: () => void;
  children?: ReactNode;
  missing?: boolean;
  priority?: boolean;
}) {
  const ban = card.banlist && (
    <span className="badge">
      {card.banlist === "semi_limited" ? (
        <>
          Semi
          <wbr />
          limitada
        </>
      ) : (
        label(BANLIST, card.banlist)
      )}
    </span>
  );
  const className = `card-tile frame-${frame(card)}${missing ? " missing" : ""}`;
  const content = (
    <>
      <span className="tile-name">{displayName(card, language)}</span>
      <span className="tile-art">
        <CardImage
          card={card}
          size="m"
          width={IMAGE_WIDTHS.m}
          height={391}
          lazy
          priority={priority}
        />
        {(ban || children) && (
          <span className="tile-marks">
            {ban}
            {children}
          </span>
        )}
      </span>
    </>
  );
  if (!onSelect) return <span className={className}>{content}</span>;
  return (
    <button
      type="button"
      className={className}
      aria-current={selected || undefined}
      onClick={onSelect}
    >
      {content}
    </button>
  );
}
