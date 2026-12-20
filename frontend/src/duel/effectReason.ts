import type { View } from "./api.ts";
import { phaseName } from "./phases.ts";

const PHASES_WITHOUT_DE = ["main1", "main2", "end"];

export function effectReason(card: string, phase: View["phase"]) {
  if (!phase) return `${card} pode usar o efeito agora.`;
  const name = phaseName(phase);
  const when = PHASES_WITHOUT_DE.includes(phase) ? `Na fase ${name}` : `Na fase de ${name}`;
  return `${when}, ${card} pode usar o efeito.`;
}
