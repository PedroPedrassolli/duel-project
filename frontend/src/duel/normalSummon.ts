import type { DuelEvent, Prompt } from "./api.ts";

const MONSTERS = 0x04;

function usedNormalSummon(event: DuelEvent, you: number) {
  if (Number(event.controller) !== you) return false;
  if (event.type === "summon") return event.kind === "normal";
  return event.type === "set" && Number(event.location) === MONSTERS;
}

export function normalSummonNote(
  prompt: Prompt | undefined,
  events: DuelEvent[] = [],
  you: number,
): string | undefined {
  if (prompt?.type !== "select_idlecmd") return undefined;
  const start = events.findLastIndex((event) => event.type === "turn");
  if (start < 0) return undefined;
  const used = events.slice(start + 1).some((event) => usedNormalSummon(event, you));
  return used ? "Invocação normal: já usada." : "Invocação normal: livre.";
}
