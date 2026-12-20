import type { DuelEvent, Place } from "./api.ts";

const GRAVE = 0x10;
const BANISHED = 0x20;
const DESTROY = 0x1;
const RELEASE = 0x2;
const BATTLE = 0x20;
const DISCARD = 0x4000;

function howItArrived(location: number, reason: number) {
  if (location === BANISHED) return "banida";
  if (reason & DESTROY) return reason & BATTLE ? "destruída em batalha" : "destruída por efeito";
  if (reason & RELEASE) return "oferecida como Tributo";
  if (reason & DISCARD) return "descartada";
  return "mandada ao cemitério";
}

export function pileKey(team: number, location: number, code: number) {
  return `${team}-${location}-${code}`;
}

export function pileNotes(events: DuelEvent[], currentTurn: number) {
  const notes = new Map<string, string>();
  let turnsAfter = events.filter((event) => event.type === "turn").length;
  for (const event of events) {
    if (event.type === "turn") {
      turnsAfter -= 1;
      continue;
    }
    if (event.type !== "move" || typeof event.code !== "number" || event.code === 0) continue;
    const to = event.to as Place;
    if (to.location !== GRAVE && to.location !== BANISHED) continue;
    const how = howItArrived(to.location, Number(event.reason));
    const turn = currentTurn - turnsAfter;
    notes.set(pileKey(to.controller, to.location, event.code), `${how} no turno ${turn}`);
  }
  return notes;
}
