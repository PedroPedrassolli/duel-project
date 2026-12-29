import { useLayoutEffect, useRef, useState } from "react";
import type { Side } from "./api.ts";
import { cardLinks } from "./links.ts";

type Line = { x1: number; y1: number; x2: number; y2: number };

export function LinkLines({ sides }: { sides: Side[] }) {
  const ref = useRef<SVGSVGElement>(null);
  const [lines, setLines] = useState<Line[]>([]);
  const links = cardLinks(sides);
  const key = links.map((link) => `${link.from}>${link.to}`).join(" ");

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
          return from && to ? [{ x1: from.x, y1: from.y, x2: to.x, y2: to.y }] : [];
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
      {lines.map((line) => (
        <g key={`${line.x1},${line.y1},${line.x2},${line.y2}`}>
          <line {...line} />
          <circle cx={line.x2} cy={line.y2} r="4" />
        </g>
      ))}
    </svg>
  );
}
