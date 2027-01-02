import { test } from "node:test";
import assert from "node:assert/strict";
import type { MatchState, Prompt, View } from "./api.ts";
import { turnBar } from "./turnBar.ts";

const NAMES = ["JadenYuki", "Syrus"];
const PLAIN = { offline: false, playback: false };

function match(view: Partial<View>, extra: Partial<MatchState> = {}): MatchState {
  return {
    id: 5,
    status: "dueling",
    winner_team: null,
    seq: 3,
    you: 0,
    players: [],
    view: { you: 0, turn: 3, turn_team: 0, phase: "main1", sides: [] as never, ...view },
    ...extra,
  };
}

const card = { code: 1, controller: 0, location: 2, sequence: 0 };
const idle = (extra: Record<string, unknown>): Prompt => ({
  type: "select_idlecmd",
  player: 0,
  ...extra,
});

test("na sua fase principal, a barra diz a fase, o que fazer e leva à Batalha; encerrar vai para o ···", () => {
  const bar = turnBar(
    match({ prompt: idle({ summonable: [card], to_bp: true, to_ep: true }) }),
    NAMES,
    PLAIN,
  );
  assert.equal(bar.heading, "Principal 1");
  assert.equal(bar.alert, false);
  assert.equal(bar.yours, true);
  assert.equal(bar.line, "Toque numa carta que brilha para jogar.");
  assert.deepEqual(bar.main, {
    kind: "phase",
    command: { label: "Ir para a Batalha", short: "Batalha", command: "battle" },
  });
  assert.deepEqual(
    bar.more.map((item) => item.command),
    ["end"],
  );
});

test("um aviso da mesa toma a linha da barra, que só tem lugar para duas", () => {
  const events = [{ id: 1, type: "turn", team: 0 }];
  const state = match({ prompt: idle({ to_ep: true }), events });
  assert.equal(turnBar(state, NAMES, PLAIN).note, "Invocação normal: livre.");
  const bar = turnBar(state, NAMES, { ...PLAIN, note: "Pêndulo sem lugar." });
  assert.deepEqual([bar.line, bar.note], ["Pêndulo sem lugar.", undefined]);
});

test("no primeiro turno, sem Batalha, o botão principal encerra o turno", () => {
  const bar = turnBar(match({ prompt: idle({ to_ep: true }) }), NAMES, PLAIN);
  assert.equal(bar.line, "Nenhuma carta pode ser jogada agora.");
  assert.deepEqual(bar.main, {
    kind: "phase",
    command: { label: "Encerrar o turno", short: "Encerrar", command: "end" },
  });
  assert.deepEqual(bar.more, []);
});

test("na batalha sem quem ataque, a barra avisa e leva à Principal 2", () => {
  const prompt = { type: "select_battlecmd", player: 0, attackable: [], to_m2: true, to_ep: true };
  const attackNote = "Ataque impedido por Performapal Partnaga.";
  const bar = turnBar(match({ phase: "battle", prompt }), NAMES, { ...PLAIN, attackNote });
  assert.equal(bar.heading, "Batalha");
  assert.equal(bar.line, attackNote);
  assert.equal(bar.main.kind === "phase" && bar.main.command.command, "main2");

  const attack = turnBar(
    match({ phase: "battle", prompt: { ...prompt, attackable: [card] } }),
    NAMES,
    { ...PLAIN, attackNote: "Ataque de 1 monstro seu impedido por Performapal Partnaga." },
  );
  assert.equal(attack.line, "Toque num monstro que brilha para atacar.");
});

test("uma pergunta para você vira Responder, com o título dela", () => {
  const prompt = { type: "select_yesno", player: 0 };
  const bar = turnBar(match({ turn_team: 1, prompt }), NAMES, { ...PLAIN, title: "Continuar?" });
  assert.equal(bar.heading, "Continuar?");
  assert.equal(bar.alert, false);
  assert.equal(bar.yours, false);
  assert.deepEqual(bar.main, { kind: "respond" });
});

test("na vez do oponente, a barra espera por ele e o botão é o da corrente, ou Pular na jogada do computador", () => {
  const theirs = match({ turn_team: 1, waiting_for: 1, phase: "main1" });
  const bar = turnBar(theirs, NAMES, PLAIN);
  assert.equal(bar.heading, "Vez de Syrus");
  assert.equal(bar.alert, false);
  assert.equal(bar.yours, false);
  assert.equal(bar.line, "Esperando Syrus…");
  assert.deepEqual(bar.main, { kind: "chain" });
  assert.deepEqual(turnBar(theirs, NAMES, { ...PLAIN, playback: true }).main, { kind: "skip" });
});

test("na sua vez, enquanto o oponente responde, a barra mostra a sua fase e espera por ele", () => {
  const bar = turnBar(match({ waiting_for: 1, phase: "battle" }), NAMES, PLAIN);
  assert.equal(bar.heading, "Batalha");
  assert.equal(bar.yours, true);
  assert.equal(bar.line, "Esperando Syrus…");
  assert.equal(turnBar(match({ phase: undefined }), NAMES, PLAIN).heading, "Sua vez");
});

test("no fim, a barra mostra o resultado e o turno, mesmo sem conexão", () => {
  const bar = turnBar(match({}, { status: "finished", winner_team: 0 }), NAMES, {
    ...PLAIN,
    offline: true,
  });
  assert.equal(bar.heading, "Você venceu!");
  assert.equal(bar.yours, false);
  assert.equal(bar.line, "Fim do duelo no turno 3.");
  assert.equal(bar.alert, false);
  assert.deepEqual(bar.main, { kind: "result" });
});

test("sem conexão, a barra avisa e mantém o botão principal", () => {
  assert.equal(turnBar(match({}), NAMES, { ...PLAIN, offline: true }).yours, false);
  const bar = turnBar(match({ turn_team: 1, waiting_for: 1 }), NAMES, { ...PLAIN, offline: true });
  assert.equal(bar.heading, "Sem conexão");
  assert.equal(bar.line, "A mesa volta sozinha quando a conexão voltar.");
  assert.equal(bar.alert, true);
  assert.deepEqual(bar.main, { kind: "chain" });
});

test("escolhendo na mesa, a barra diz a tarefa no lugar do Responder", () => {
  const prompt = { type: "select_place", player: 0, count: 1, placing: 1 };
  const task = { heading: "Escolha a zona", line: "Toque em outra zona." };
  const bar = turnBar(match({ prompt }), NAMES, { ...PLAIN, task });
  assert.equal(bar.heading, "Escolha a zona");
  assert.equal(bar.line, "Toque em outra zona.");
  assert.equal(bar.main.kind, "task");
});

test("no duelo com Link, o lance do rival e o combate aparecem na linha da barra", () => {
  const news = "Destruída: Kuriboh. Você perdeu 800 PV.";
  const waiting = turnBar(match({ turn_team: 1, waiting_for: 1 }), NAMES, { ...PLAIN, news });
  assert.equal(waiting.line, news);
  assert.equal(
    turnBar(match({ turn_team: 1, waiting_for: 1 }), NAMES, PLAIN).line,
    "Esperando Syrus…",
  );
});
