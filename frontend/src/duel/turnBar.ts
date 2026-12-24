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

export type BarMain =
  | { kind: "result" }
  | { kind: "skip" }
  | { kind: "phase"; command: PhaseCommand }
  | { kind: "all" }
  | { kind: "respond" }
  | { kind: "chain" };

export type TurnBarState = {
  heading: string;
  yours: boolean;
  line: string;
  note?: string;
  alert: boolean;
  main: BarMain;
  more: PhaseCommand[];
};

type Options = { title?: string; offline: boolean; playback: boolean };

export function turnBar(
  state: MatchState,
  names: string[],
  options: Options,
  wanted?: string,
): TurnBarState {
  const bar = wantedFirst(barFor(state, names, options), wanted);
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
      line: guidance(prompt),
      note: normalSummonNote(prompt, view.events, state.you),
      alert: false,
      main: first ? { kind: "phase", command: first } : { kind: "all" },
      more: rest,
    };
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
    line: waiting === state.you ? "Esperando a mesa…" : `Esperando ${name(waiting)}…`,
    alert: false,
    main: options.playback ? { kind: "skip" } : { kind: "chain" },
    more: [],
  };
}

function guidance(prompt: Prompt) {
  if (prompt.type === "select_battlecmd") {
    return noAttackers(prompt)
      ? "Nenhum monstro seu pode atacar agora."
      : "Toque num monstro que brilha para atacar.";
  }
  return commands(prompt).length > 0
    ? "Toque numa carta que brilha para jogar."
    : "Nenhuma carta pode ser jogada agora.";
}

function wantedFirst(bar: TurnBarState, wanted?: string): TurnBarState {
  const found = bar.more.find((item) => item.command === wanted);
  if (!found || bar.main.kind !== "phase") return bar;
  const more = [bar.main.command, ...bar.more.filter((item) => item !== found)];
  return { ...bar, main: { kind: "phase", command: found }, more };
}
