import { ARROWS, arrowTurn } from "../duel/linkArrows.ts";

export function LinkCompass({ arrows = 0 }: { arrows?: number }) {
  return (
    <svg className="link-compass" viewBox="0 0 30 30" aria-hidden="true">
      <rect x="10.5" y="10.5" width="9" height="9" rx="1.5" />
      {ARROWS.map(([bit, right, up]) => (
        <path
          key={bit}
          className={arrows & bit ? "on" : undefined}
          d={right && up ? "M-3.4-3.4H3.4V3.4Z" : "M-4.2 2.6 0-3 4.2 2.6Z"}
          transform={`translate(${15 + right * 10} ${15 - up * 10}) rotate(${arrowTurn(right, up)})`}
        />
      ))}
    </svg>
  );
}
