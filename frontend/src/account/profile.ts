import type { Profile } from "./api.ts";

export function duelTotals(record: Profile["record"]) {
  const sides = [record.player, record.character];
  const wins = sides.reduce((sum, side) => sum + side.wins, 0);
  const duels = sides.reduce((sum, side) => sum + side.wins + side.losses + side.draws, 0);
  return { duels, wins, rate: duels === 0 ? 0 : Math.round((wins * 100) / duels) };
}

export function levelProgress(next: Profile["next_level"]) {
  if (!next) return null;
  const span = next.to - next.from;
  const done = Math.min(Math.max(next.earned - next.from, 0), span);
  return { done, span, missing: Math.max(next.to - next.earned, 0) };
}
