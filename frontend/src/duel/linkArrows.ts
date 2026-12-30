import type { CardSummary } from "../catalog/api.ts";
import type { FieldCard, Side } from "./api.ts";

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

const EXTRA_COLUMNS: Record<number, number> = { 5: 1, 6: 3 };
const MONSTERS = 4;

export type PointedMark = { right: number; up: number; mine: boolean };
export type Pointed = Map<string, PointedMark[]>;
export type Pointing = { arrows: number; team: number; sequence: number };

function zoneAt(team: number, column: number, row: number) {
  if (column < 0 || column > 4) return undefined;
  if (row === 0) return `${team}-${MONSTERS}-${column}`;
  if (row === 1 && column === 1) return `${team}-${MONSTERS}-5`;
  if (row === 1 && column === 3) return `${team}-${MONSTERS}-6`;
  if (row === 2) return `${1 - team}-${MONSTERS}-${4 - column}`;
  return undefined;
}

export function targetOf({ team, sequence }: Pointing, right: number, up: number) {
  const column = EXTRA_COLUMNS[sequence] ?? sequence;
  return zoneAt(team, column + right, (sequence > 4 ? 1 : 0) + up);
}

export function sameZone(place: string) {
  const [team = 0, location, sequence = 0] = place.split("-").map(Number);
  return location === MONSTERS && sequence > 4
    ? `${1 - team}-${MONSTERS}-${11 - sequence}`
    : undefined;
}

const arrowsOf = (card: FieldCard | null | undefined, cards: Map<number, CardSummary>) =>
  card?.code && !card.face_down ? cards.get(card.code)?.arrows : undefined;

export function linksOn(sides: Side[], cards: Map<number, CardSummary>): Pointing[] {
  return sides.flatMap(({ team, monsters }) =>
    monsters.flatMap((card, sequence) => {
      const arrows = arrowsOf(card, cards);
      return arrows ? [{ arrows, team, sequence }] : [];
    }),
  );
}

export function pointedZones(links: Pointing[], you: number): Pointed {
  const zones: Pointed = new Map();
  for (const link of links) {
    const mine = link.team === you;
    for (const [bit, right, up] of ARROWS) {
      const place = link.arrows & bit ? targetOf(link, right, up) : undefined;
      if (!place) continue;
      const mark = mine ? { right: -right, up: -up, mine } : { right, up, mine };
      for (const name of [place, sameZone(place)])
        if (name) zones.set(name, [...(zones.get(name) ?? []), mark]);
    }
  }
  return zones;
}

export function linkZoneScore(
  sides: Side[],
  cards: Map<number, CardSummary>,
  placed?: CardSummary,
) {
  const links = linksOn(sides, cards);
  return ({ player, sequence }: { player: number; sequence: number }) => {
    if (placed?.arrows) {
      const link = { arrows: placed.arrows, team: player, sequence };
      const own = pointedCards(link, sides).filter(
        ({ place, card }) => !card && place.startsWith(`${player}-`),
      );
      return own.length * 2 + (sequence > 4 ? 1 : 0);
    }
    const marks = pointedZones(links, player).get(`${player}-${MONSTERS}-${sequence}`) ?? [];
    return (marks.some(({ mine }) => mine) ? 2 : 0) - (marks.some(({ mine }) => !mine) ? 1 : 0);
  };
}

function pointedCards(link: Pointing, sides: Side[]) {
  return ARROWS.flatMap(([bit, right, up]) => {
    const place = link.arrows & bit ? targetOf(link, right, up) : undefined;
    if (!place) return [];
    const card = [place, sameZone(place)].flatMap((name) => cardAt(name, sides))[0];
    return [{ place, card }];
  });
}

export function pointedText(
  code: number | null,
  sides: Side[],
  cards: Map<number, CardSummary>,
  nameOf: (code: number) => string,
) {
  return linksOn(sides, cards)
    .filter(
      ({ team, sequence }) => cardAt(`${team}-${MONSTERS}-${sequence}`, sides)[0]?.code === code,
    )
    .map((link) => {
      const targets = pointedCards(link, sides);
      const names = targets.flatMap(({ card }) =>
        card ? [card.code ? nameOf(card.code) : "carta virada para baixo"] : [],
      );
      const empty = targets.length - names.length;
      if (empty > 0) names.push(empty === 1 ? "1 zona vazia" : `${empty} zonas vazias`);
      return names.length > 0 ? joined(names) : "nenhuma zona";
    });
}

const joined = (names: string[]) =>
  names.length > 1 ? `${names.slice(0, -1).join(", ")} e ${names.at(-1)}` : (names[0] ?? "");

function cardAt(place: string | undefined, sides: Side[]) {
  const [team, , sequence = -1] = place?.split("-").map(Number) ?? [];
  const card = sides.find((side) => side.team === team)?.monsters[sequence];
  return card ? [card] : [];
}

export function arrowTurn(right: number, up: number) {
  if (right && up) return right > 0 ? (up > 0 ? 0 : 90) : up > 0 ? -90 : 180;
  return right ? right * 90 : up > 0 ? 0 : 180;
}

export function arrowsText(arrows = 0) {
  return joined(ARROWS.flatMap(([bit, , , name]) => (arrows & bit ? [name] : [])));
}
