import type { Prompt } from "./api.ts";

type CommandCard = {
  code: number;
  controller: number;
  location: number;
  sequence: number;
  description?: number;
  text?: string | null;
};

export type Command = {
  verb: string;
  prefix: string;
  command: string;
  index: number;
  card: CommandCard;
};

const SPELLS = 0x08;
const SCALE = 1160;

type Group = [string, string, string, string];

const IDLE: Group[] = [
  ["summonable", "summon", "Invocar", "Invocar"],
  ["spsummonable", "spsummon", "Invocar por Invocação-Especial", "Invocar por Invocação-Especial"],
  ["repositionable", "reposition", "Mudar a posição", "Mudar a posição de"],
  ["msetable", "mset", "Baixar", "Baixar"],
  ["ssetable", "sset", "Baixar", "Baixar"],
  ["activatable", "activate", "Ativar", "Ativar"],
];

const BATTLE: Group[] = [
  ["attackable", "attack", "Atacar", "Atacar com"],
  ["activatable", "activate", "Ativar", "Ativar"],
];

export const isCommandPrompt = (prompt?: Prompt) =>
  prompt?.type === "select_idlecmd" || prompt?.type === "select_battlecmd";

export const noAttackers = (prompt?: Prompt) =>
  prompt?.type === "select_battlecmd" && !(prompt.attackable as unknown[] | undefined)?.length;

const placeKey = (card: Pick<CommandCard, "controller" | "location" | "sequence">) =>
  `${card.controller}-${card.location}-${card.sequence}`;

export function commands(prompt?: Prompt): Command[] {
  if (!isCommandPrompt(prompt)) return [];
  const groups = prompt?.type === "select_idlecmd" ? IDLE : BATTLE;
  return groups.flatMap(([key, command, verb, prefix]) => {
    const cards = (prompt?.[key] as CommandCard[] | undefined) ?? [];
    return cards.map((card, index) => ({
      verb,
      prefix,
      ...pendulum(command, card),
      command,
      index,
      card,
    }));
  });
}

function pendulum(command: string, card: CommandCard) {
  if (command === "spsummon" && card.location === SPELLS)
    return { verb: "Fazer a Invocação-Pêndulo", prefix: "Fazer a Invocação-Pêndulo com" };
  if (command === "activate" && card.description === SCALE)
    return { verb: "Colocar na Zona de Pêndulo", prefix: "Colocar na Zona de Pêndulo:" };
  return undefined;
}

export function commandsByPlace(prompt?: Prompt): Map<string, Command[]> {
  const byPlace = new Map<string, Command[]>();
  for (const item of commands(prompt)) {
    const key = placeKey(item.card);
    byPlace.set(key, [...(byPlace.get(key) ?? []), item]);
  }
  return byPlace;
}

export type PhaseCommand = { label: string; short: string; command: string };

const TO_BATTLE = { label: "Ir para a Batalha", short: "Batalha", command: "battle" };
const TO_MAIN2 = { label: "Ir para a Principal 2", short: "Principal 2", command: "main2" };
const END_TURN = { label: "Encerrar o turno", short: "Encerrar", command: "end" };

export function phaseCommands(prompt?: Prompt): PhaseCommand[] {
  if (prompt?.type === "select_idlecmd") {
    return [prompt.to_bp ? TO_BATTLE : null, prompt.to_ep ? END_TURN : null].filter(
      (item) => item !== null,
    );
  }
  if (prompt?.type === "select_battlecmd") {
    return [prompt.to_m2 ? TO_MAIN2 : null, prompt.to_ep ? END_TURN : null].filter(
      (item) => item !== null,
    );
  }
  return [];
}
