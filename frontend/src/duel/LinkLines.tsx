import { useLayoutEffect, useRef, useState } from "react";
import type { Side } from "./api.ts";
import { cardLinks } from "./links.ts";

type Line = { pair: string; x1: number; y1: number; x2: number; y2: number };

export function LinkLines({ sides }: { sides: Side[] }) {
  const ref = useRef<SVGSVGElement>(null);
  const [lines, setLines] = useState<Line[]>([]);
  const pairs = new Set(cardLinks(sides).map((link) => `${link.from}>${link.to}`));
  const key = [...pairs].join(" ");

  useLayoutEffect(() => {
    const svg = ref.current;
    const board = svg?.parentElement;
    if (!svg || !board) return;
    const measure = () => {
      const box = svg.getBoundingClientRect();
      const center = (place: string) => {
        const zone = board.querySelector(`[data-place="${place}"]`)?.getBoundingClientRect();
        return zone && { x: zone.x + zone.width / 2 - box.x, y: zone.y + zone.height / 2 - box.y };
      };
      setLines(
        key.split(" ").flatMap((pair) => {
          const [from, to] = pair.split(">").map(center);
          return from && to ? [{ pair, x1: from.x, y1: from.y, x2: to.x, y2: to.y }] : [];
        }),
      );
    };
    measure();
    const observer = new ResizeObserver(measure);
    for (const part of [board, ...board.querySelectorAll(":scope > *, .side > *")]) {
      observer.observe(part);
    }
    return () => observer.disconnect();
  }, [key]);

  if (!key) return null;
  return (
    <svg ref={ref} className="link-lines" aria-hidden="true">
      {lines.map(({ pair, ...ends }) => (
        <g key={pair}>
          <line {...ends} />
          <circle cx={ends.x2} cy={ends.y2} r="4" />
        </g>
      ))}
    </svg>
  );
}
