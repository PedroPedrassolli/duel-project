import type { MatchState, Prompt } from "./api.ts";
import {
  commands,
  isCommandPrompt,
  noAttackers,
  phaseCommands,
  type PhaseCommand,
} from "./commands.ts";
import { normalSummonNote } from "./normalSummon.ts";
import { phaseName } from "./phases.ts";
import { resultTitle } from "./status.ts";
import type { TableTask } from "./tableTask.ts";

export type BarMain =
  | { kind: "result" }
  | { kind: "skip" }
  | { kind: "phase"; command: PhaseCommand }
  | { kind: "all" }
  | { kind: "respond" }
  | { kind: "chain" }
  | { kind: "task" };

export type TurnBarState = {
  heading: string;
  yours: boolean;
  line: string;
  note?: string;
  alert: boolean;
  main: BarMain;
  more: PhaseCommand[];
};

type Options = {
  title?: string;
  attackNote?: string;
  offline: boolean;
  playback: boolean;
  task?: Pick<TableTask, "heading" | "line">;
  news?: string;
  note?: string;
};

export function turnBar(state: MatchState, names: string[], options: Options): TurnBarState {
  const bar = barFor(state, names, options);
  if (!options.offline || state.status === "finished") return bar;
  return {
    ...bar,
    heading: "Sem conexão",
    yours: false,
    line: "A mesa volta sozinha quando a conexão voltar.",
    alert: true,
  };
}

function barFor(state: MatchState, names: string[], options: Options): TurnBarState {
  const { view } = state;
  const name = (team: number) => names[team] ?? "Duelista";
  if (state.status === "finished") {
    return {
      heading: resultTitle({ state, names }),
      yours: false,
      line: `Fim do duelo no turno ${view.turn}.`,
      alert: false,
      main: { kind: "result" },
      more: [],
    };
  }
  const prompt = view.prompt;
  const yourTurn = view.turn_team === state.you;
  const phase = yourTurn && view.phase ? phaseName(view.phase) : null;
  if (prompt && isCommandPrompt(prompt)) {
    const [first, ...rest] = phaseCommands(prompt);
    return {
      heading: phase ?? "Sua vez",
      yours: true,
      line: options.note ?? options.news ?? guidance(prompt, options.attackNote),
      note: options.note ? undefined : normalSummonNote(prompt, view.events, state.you),
      alert: false,
      main: first ? { kind: "phase", command: first } : { kind: "all" },
      more: rest,
    };
  }
  if (prompt && options.task) {
    return { ...options.task, yours: false, alert: false, main: { kind: "task" }, more: [] };
  }
  if (prompt) {
    return {
      heading: options.title ?? "Sua vez",
      yours: false,
      line: "Toque em Responder para escolher.",
      alert: false,
      main: { kind: "respond" },
      more: [],
    };
  }
  const waiting = view.waiting_for ?? view.turn_team;
  return {
    heading: yourTurn ? (phase ?? "Sua vez") : `Vez de ${name(view.turn_team)}`,
    yours: yourTurn,
    line:
      options.news ?? (waiting === state.you ? "Esperando a mesa…" : `Esperando ${name(waiting)}…`),
    alert: false,
    main: options.playback ? { kind: "skip" } : { kind: "chain" },
    more: [],
  };
}

function guidance(prompt: Prompt, attackNote?: string) {
  if (prompt.type === "select_battlecmd") {
    return noAttackers(prompt) && attackNote
      ? attackNote
      : "Toque num monstro que brilha para atacar.";
  }
  return commands(prompt).length > 0
    ? "Toque numa carta que brilha para jogar."
    : "Nenhuma carta pode ser jogada agora.";
}
