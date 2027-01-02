import { listNames } from "../format.ts";

export const ARROWS = [
  [0x40, -1, 1, "cima à esquerda"],
  [0x80, 0, 1, "cima"],
  [0x100, 1, 1, "cima à direita"],
  [0x20, 1, 0, "direita"],
  [0x4, 1, -1, "baixo à direita"],
  [0x2, 0, -1, "baixo"],
  [0x1, -1, -1, "baixo à esquerda"],
  [0x8, -1, 0, "esquerda"],
] as const;

export function arrowTurn(right: number, up: number) {
  if (right && up) return right > 0 ? (up > 0 ? 0 : 90) : up > 0 ? -90 : 180;
  return right ? right * 90 : up > 0 ? 0 : 180;
}

export function arrowsText(arrows = 0) {
  return listNames(ARROWS.flatMap(([bit, , , name]) => (arrows & bit ? [name] : [])));
}

export const hasArrows = (arrows = 0, wanted: number) => (arrows & wanted) === wanted;
