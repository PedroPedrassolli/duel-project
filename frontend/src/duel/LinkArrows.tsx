import { ARROWS } from "./linkArrows.ts";

export function LinkArrows({ arrows }: { arrows: number }) {
  return (
    <svg className="link-arrows" viewBox="0 0 100 100" aria-hidden="true">
      {ARROWS.map(([bit, right, up]) => (
        <path
          key={bit}
          className={arrows & bit ? "on" : undefined}
          d={right && up ? "M-8 -8H8V8Z" : "M-11 5L0 -7L11 5Z"}
          transform={`translate(${50 + right * 42} ${50 - up * 42}) rotate(${turn(right, up)})`}
        />
      ))}
    </svg>
  );
}

function turn(right: number, up: number) {
  if (right && up) return right > 0 ? (up > 0 ? 0 : 90) : up > 0 ? -90 : 180;
  return right ? right * 90 : up > 0 ? 0 : 180;
}
