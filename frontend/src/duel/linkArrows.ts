import type { CardSummary } from "../catalog/api.ts";
import { ARROWS } from "../catalog/arrows.ts";
import { listNames } from "../format.ts";
import type { FieldCard, Side } from "./api.ts";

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

function pointedCards(link: Pointing, sides: Side[]) {
  return ARROWS.flatMap(([bit, right, up]) => {
    const place = link.arrows & bit ? targetOf(link, right, up) : undefined;
    if (!place) return [];
    const card = [place, sameZone(place)].flatMap((name) => cardAt(name, sides))[0];
    return [{ place, card }];
  });
}

type Names = {
  code: number | null;
  sides: Side[];
  cards: Map<number, CardSummary>;
  nameOf: (code: number) => string;
};

export type ArrowNote = { title: string; text: string };

export function arrowNotes({ code, sides, cards, nameOf }: Names): ArrowNote[] {
  if (code === null) return [];
  const links = linksOn(sides, cards).map((link) => ({ link, targets: pointedCards(link, sides) }));
  const cardOf = ({ team, sequence }: Pointing) =>
    cardAt(`${team}-${MONSTERS}-${sequence}`, sides)[0];
  const name = (card: FieldCard) => (card.code ? nameOf(card.code) : "carta virada para baixo");
  const aims = (from: number, at: FieldCard | null | undefined) =>
    links[from]?.targets.some(({ card }) => card === at);
  return sides
    .flatMap(({ monsters }) => monsters)
    .filter((card) => card !== null && card.code === code)
    .flatMap((card) => {
      const own = links.findIndex(({ link }) => cardOf(link) === card);
      const targets = links[own]?.targets ?? [];
      const names = targets.flatMap((target) => (target.card ? [name(target.card)] : []));
      const empty = targets.length - names.length;
      if (empty > 0) names.push(empty === 1 ? "1 zona vazia" : `${empty} zonas vazias`);
      const pointing = links.flatMap(({ link }, index) => {
        const other = cardOf(link);
        return other && other !== card && aims(index, card) ? [other] : [];
      });
      const mutual = pointing.filter((other) => aims(own, other));
      const only = pointing.filter((other) => !mutual.includes(other));
      return [
        ...(own < 0 ? [] : [{ title: "Aponta para", text: listNames(names) || "nenhuma zona" }]),
        ...(mutual.length > 0
          ? [{ title: "Co-linkado com", text: listNames(mutual.map(name)) }]
          : []),
        ...(only.length > 0 ? [{ title: "Apontada por", text: listNames(only.map(name)) }] : []),
      ];
    });
}

function cardAt(place: string | undefined, sides: Side[]) {
  const [team, , sequence = -1] = place?.split("-").map(Number) ?? [];
  const card = sides.find((side) => side.team === team)?.monsters[sequence];
  return card ? [card] : [];
}
