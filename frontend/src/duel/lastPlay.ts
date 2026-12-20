import type { DuelEvent, Place } from "./api.ts";

const PLAYS = ["summon", "set", "chain", "attack"];

export function lastPlay(events: DuelEvent[], you: number) {
  for (const event of events.toReversed()) {
    if (!PLAYS.includes(event.type)) continue;
    const card = event.type === "attack" ? (event.attacker as Place) : event;
    if (Number(card.controller) !== you && typeof card.code === "number" && card.code > 0) {
      return { event, code: card.code };
    }
  }
  return null;
}

const FIELD = [0x04, 0x08];

function fieldPlace(card: Partial<Place>) {
  const location = Number(card.location);
  if (!FIELD.includes(location)) return undefined;
  return `${card.controller}-${location}-${card.sequence}`;
}

export function opponentMoveThisTurn(events: DuelEvent[], you: number) {
  const start = events.findLastIndex((event) => event.type === "turn");
  for (const event of events.slice(start + 1).toReversed()) {
    if (!PLAYS.includes(event.type)) continue;
    const card = (event.type === "attack" ? event.attacker : event) as Partial<Place>;
    if (Number(card.controller) !== you) return { event, place: fieldPlace(card) };
  }
  return null;
}
