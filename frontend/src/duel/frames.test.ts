import { mock, test } from "node:test";
import assert from "node:assert/strict";
import type { Frame, MatchState, View } from "./api.ts";
import { playFrames, shownState, stepTimes } from "./frames.ts";

const view = (events: number[]): View => ({
  you: 1,
  turn: 3,
  turn_team: 0,
  sides: [] as unknown as View["sides"],
  events: events.map((id) => ({ id, type: "move" })),
});

test("cada quadro fica um passo na mesa, e no fim volta a mesa de agora", () => {
  mock.timers.enable({ apis: ["setTimeout"] });
  const shown: (number | null)[] = [];
  const frames: Frame[] = [
    { step: 4, view: view([10]) },
    { step: 6, view: view([11, 12]) },
  ];
  playFrames(frames, [700, 300], (frame) => shown.push(frame?.step ?? null));

  mock.timers.tick(0);
  assert.deepEqual(shown, [4]);
  mock.timers.tick(699);
  assert.deepEqual(shown, [4]);
  mock.timers.tick(1);
  assert.deepEqual(shown, [4, 6]);
  mock.timers.tick(299);
  assert.deepEqual(shown, [4, 6]);
  mock.timers.tick(1);
  assert.deepEqual(shown, [4, 6, null]);
  mock.timers.reset();
});

const steps = (count: number, type = "chain"): Frame[] =>
  Array.from({ length: count }, (_, step) => ({
    step,
    view: { ...view([]), events: [{ id: step, type }] },
  }));
const total = (times: number[]) => times.reduce((sum, time) => sum + time, 0);

test("até seis passos, cada um fica um segundo; na jogada longa o ritmo aperta (report 23)", () => {
  assert.deepEqual(stepTimes(steps(3), "normal"), [1000, 1000, 1000]);
  assert.equal(total(stepTimes(steps(6), "normal")), 6000);
  assert.equal(total(stepTimes(steps(12), "normal")), 6000);
  assert.equal(total(stepTimes(steps(20), "normal")), 8000);
  assert.equal(total(stepTimes(steps(20), "fast")), 4000);
});

test("na jogada longa, o ataque continua na tela até a seta acabar", () => {
  const [, attack] = [...steps(1), ...steps(1, "attack"), ...steps(18)].map((_, index, all) =>
    Math.round(stepTimes(all, "normal")[index] ?? 0),
  );
  assert.equal(attack, 900);
});

test("pular cancela os passos que faltam", () => {
  mock.timers.enable({ apis: ["setTimeout"] });
  const shown: (number | null)[] = [];
  const stop = playFrames([{ step: 4, view: view([10]) }], [350], (frame) =>
    shown.push(frame?.step ?? null),
  );
  mock.timers.tick(0);
  stop();
  mock.timers.tick(1000);
  assert.deepEqual(shown, [4]);
  mock.timers.reset();
});

test("a mesa do passo mostra o histórico até ele, a vez do computador e nenhuma pergunta", () => {
  const state = {
    id: 7,
    status: "finished",
    you: 1,
    seq: 9,
    winner_team: 0,
    players: [],
    view: { ...view([10, 11, 12, 13]), prompt: { type: "select_idlecmd" } },
  } as unknown as MatchState;
  const shown = shownState(state, { step: 6, view: view([11, 12]) });

  assert.deepEqual(
    [shown.status, shown.view.waiting_for, shown.view.prompt, shown.view.events?.map((e) => e.id)],
    ["dueling", 0, undefined, [10, 11, 12]],
  );
});

test("na jogada longa, o passo mostra os eventos dele mesmo que o histórico já tenha cortado", () => {
  const state = {
    id: 7,
    you: 1,
    view: view([70, 71, 72]),
  } as unknown as MatchState;
  const shown = shownState(state, { step: 6, view: view([11, 12]) });
  assert.deepEqual(
    shown.view.events?.map((event) => event.id),
    [11, 12],
  );
});
