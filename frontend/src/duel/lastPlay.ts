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
