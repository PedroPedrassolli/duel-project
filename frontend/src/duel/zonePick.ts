import type { Prompt } from "./api.ts";
import { freeZones, type Zone } from "./announce.ts";

export type ZonePick = { free: Map<string, Zone>; suggested?: string };
export type ZoneScore = (zone: Zone) => number;

const MIDDLE_FIRST = [2, 1, 3, 0, 4, 5, 6];

function zonePlace(zone: Zone) {
  return `${zone.player}-${zone.location}-${zone.sequence}`;
}

export function suggestedZone(
  prompt: Prompt,
  zones: Zone[],
  score: ZoneScore = () => 0,
): Zone | undefined {
  if (prompt.type !== "select_place") return undefined;
  const order = (zone: Zone) => MIDDLE_FIRST.indexOf(zone.sequence);
  return zones
    .filter((zone) => zone.player === prompt.player)
    .sort((a, b) => score(b) - score(a) || order(a) - order(b))[0];
}

export function zonePick(prompt?: Prompt, score?: ZoneScore): ZonePick | undefined {
  if (!prompt || Number(prompt.count) !== 1) return undefined;
  if (prompt.type !== "select_place" && prompt.type !== "select_disfield") return undefined;
  const zones = freeZones(prompt);
  const suggested = suggestedZone(prompt, zones, score);
  return {
    free: new Map(zones.map((zone) => [zonePlace(zone), zone])),
    suggested: suggested && zonePlace(suggested),
  };
}
