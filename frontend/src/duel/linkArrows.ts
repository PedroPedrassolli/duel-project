import type { CardSummary } from "../catalog/api.ts";
import type { Side } from "./api.ts";

export const ARROWS = [
  [0x40, -1, 1],
  [0x80, 0, 1],
  [0x100, 1, 1],
  [0x8, -1, 0],
  [0x20, 1, 0],
  [0x1, -1, -1],
  [0x2, 0, -1],
  [0x4, 1, -1],
] as const;

const EXTRA_COLUMNS: Record<number, number> = { 5: 1, 6: 3 };

function zoneAt(team: number, column: number, row: number): string | undefined {
  if (column < 0 || column > 4) return undefined;
  if (row === 0) return `${team}-4-${column}`;
  if (row === -1) return `${team}-8-${column}`;
  if (row === 1 && column === 1) return `${team}-4-5`;
  if (row === 1 && column === 3) return `${team}-4-6`;
  if (row === 2) return `${1 - team}-4-${4 - column}`;
  return undefined;
}

const otherName = (place: string) => {
  const [team, , zone] = place.split("-").map(Number);
  return zone === 5 || zone === 6 ? `${1 - (team ?? 0)}-4-${11 - zone}` : undefined;
};

export function pointedZones(sides: Side[], cards: Map<number, CardSummary>): Set<string> {
  const places = new Set<string>();
  for (const side of sides)
    side.monsters.forEach((card, sequence) => {
      const arrows = card?.code && !card.face_down ? cards.get(card.code)?.arrows : undefined;
      if (!arrows) return;
      const column = EXTRA_COLUMNS[sequence] ?? sequence;
      const row = sequence > 4 ? 1 : 0;
      for (const [bit, right, up] of ARROWS) {
        const place = arrows & bit ? zoneAt(side.team, column + right, row + up) : undefined;
        if (!place) continue;
        places.add(place);
        const other = otherName(place);
        if (other) places.add(other);
      }
    });
  return places;
}

const SYMBOLS = ["↖", "↑", "↗", "←", "→", "↙", "↓", "↘"];

export const arrowText = (arrows = 0) =>
  ARROWS.flatMap(([bit], index) => (arrows & bit ? SYMBOLS[index] : [])).join("");

export const ARROW_NAMES: [number, string, string][] = [
  [0x40, "↖", "Cima, esquerda"],
  [0x80, "↑", "Cima"],
  [0x100, "↗", "Cima, direita"],
  [0x20, "→", "Direita"],
  [0x4, "↘", "Baixo, direita"],
  [0x2, "↓", "Baixo"],
  [0x1, "↙", "Baixo, esquerda"],
  [0x8, "←", "Esquerda"],
];
