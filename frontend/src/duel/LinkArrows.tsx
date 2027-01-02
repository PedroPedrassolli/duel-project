import { ARROWS, arrowTurn } from "../catalog/arrows.ts";
import { targetOf } from "./linkArrows.ts";

export function LinkArrows({ arrows, place }: { arrows: number; place: string }) {
  const [team = 0, , sequence = 0] = place.split("-").map(Number);
  const link = { arrows, team, sequence };
  return (
    <svg className="link-arrows" viewBox="0 0 100 143" aria-hidden="true">
      {ARROWS.map(([bit, right, up]) =>
        arrows & bit ? (
          <path
            key={bit}
            className={targetOf(link, right, up) ? undefined : "outside"}
            d={right && up ? "M-13-13H9V9Z" : "M-15 8 0-8 15 8Z"}
            transform={`translate(${50 + right * 44} ${71.5 - up * 65}) rotate(${arrowTurn(right, up)})`}
          />
        ) : null,
      )}
    </svg>
  );
}
