import type { Prompt } from "./api.ts";
import { freeZones, type Zone } from "./announce.ts";

export type ZonePick = { free: Map<string, Zone>; suggested?: string };

const MIDDLE_FIRST = [2, 1, 3, 0, 4, 5, 6];

const zonePlace = (player: number, location: number, sequence: number) =>
  `${player}-${location}-${sequence}`;

const placeOf = (zone: Zone) => zonePlace(zone.player, zone.location, zone.sequence);

export function suggestedZone(prompt: Prompt, zones: Zone[]): Zone | undefined {
  if (prompt.type !== "select_place") return undefined;
  const [player = -1, location = -1, sequence = -1] = (prompt.suggested as number[]) ?? [];
  const chosen = zones.find((zone) => placeOf(zone) === zonePlace(player, location, sequence));
  const order = (zone: Zone) => MIDDLE_FIRST.indexOf(zone.sequence);
  const own = zones.filter((zone) => zone.player === prompt.player);
  return chosen ?? own.sort((a, b) => order(a) - order(b))[0];
}

export function zonePick(prompt?: Prompt): ZonePick | undefined {
  if (!prompt || Number(prompt.count) !== 1) return undefined;
  if (prompt.type !== "select_place" && prompt.type !== "select_disfield") return undefined;
  const zones = freeZones(prompt);
  const suggested = suggestedZone(prompt, zones);
  return {
    free: new Map(zones.map((zone) => [placeOf(zone), zone])),
    suggested: suggested && placeOf(suggested),
  };
}
