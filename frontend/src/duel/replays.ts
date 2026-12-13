import type { MatchSummary } from "./api.ts";

export const RESULTS: Record<MatchSummary["result"], string> = {
  win: "Vitória",
  loss: "Derrota",
  draw: "Empate",
};

const ENDINGS: Record<string, string> = {
  duel: "No duelo",
  surrender: "Desistência",
  timeout: "Tempo da jogada",
  time_limit: "Limite do duelo",
  admin: "Encerrado pela moderação",
};

export const ending = (reason: string | null) => ENDINGS[reason ?? ""] ?? "No duelo";

export function duration(seconds: number) {
  if (seconds < 60) return "menos de 1 min";
  const minutes = Math.round(seconds / 60);
  if (minutes < 60) return `${minutes} min`;
  const rest = minutes % 60;
  return rest === 0 ? `${minutes / 60} h` : `${Math.floor(minutes / 60)} h ${rest} min`;
}
