import type { View } from "./api.ts";

type Phase = NonNullable<View["phase"]>;

export const PHASES: readonly (readonly [Phase, string])[] = [
  ["draw", "Compra"],
  ["standby", "Apoio"],
  ["main1", "Principal 1"],
  ["battle", "Batalha"],
  ["main2", "Principal 2"],
  ["end", "Final"],
];

export function phaseName(phase: View["phase"]) {
  return PHASES.find(([key]) => key === phase)?.[1] ?? "Duelo";
}
