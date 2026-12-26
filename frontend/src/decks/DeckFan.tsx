import { imageUrl } from "../catalog/cards.ts";
import "./deck-fan.css";

export function DeckFan({ cover }: { cover: number[] }) {
  return (
    <span className="deck-fan" aria-hidden="true">
      {cover.length === 0 ? (
        <span className="deck-fan-back" />
      ) : (
        cover.map((image, index) => (
          <img
            key={image}
            className={`deck-fan-card fan-${cover.length}-${index}`}
            src={imageUrl(image, "m")}
            alt=""
            width={268}
            height={391}
            loading="lazy"
            decoding="async"
          />
        ))
      )}
    </span>
  );
}
