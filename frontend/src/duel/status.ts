import type { MatchState } from "./api.ts";

export type StatusProps = {
  state: MatchState;
  names: string[];
  surrendering: boolean;
  onSurrender: () => void;
  onTimeUp: () => void;
};

export function resultTitle({ state, names }: Pick<StatusProps, "state" | "names">) {
  const winner = state.winner_team;
  if (state.finish_reason === "admin") return "Duelo encerrado.";
  if (winner === null) return "Empate.";
  return winner === state.you ? "Você venceu!" : `${names[winner]} venceu.`;
}
