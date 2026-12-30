import { test } from "node:test";
import assert from "node:assert/strict";
import { animationTime, lastCoin, lastId, lpChanges } from "./motion.ts";

test("lpChanges guarda a última mudança de PV de cada time", () => {
  const events = [
    { id: 1, type: "lp", team: 1, kind: "damage", amount: 500 },
    { id: 2, type: "draw", team: 0, count: 1 },
    { id: 3, type: "lp", team: 1, kind: "recover", amount: 1000 },
    { id: 4, type: "lp", team: 0, kind: "cost", amount: 800 },
  ];
  const changes = lpChanges(events);
  assert.deepEqual([...changes.keys()].sort(), [0, 1]);
  assert.equal(changes.get(1)?.id, 3);
  assert.equal(changes.get(0)?.kind, "cost");
});

test("lastCoin é a última moeda jogada, de qualquer time", () => {
  const events = [
    { id: 1, type: "coin", team: 0, results: [1] },
    { id: 2, type: "coin", team: 1, results: [0, 1] },
    { id: 3, type: "dice", team: 0, results: [4] },
    { id: 4, type: "lp", team: 1, kind: "damage", amount: 500 },
  ];
  assert.equal(lastCoin(events)?.id, 2);
  assert.equal(lastCoin(events.slice(2)), undefined);
});

test("animationTime é o tempo da animação mais longa, e zero para o que não anima", () => {
  const phase = { id: 1, type: "phase" };
  const move = { id: 2, type: "move" };
  const attack = { id: 3, type: "attack" };
  const coin = { id: 4, type: "coin", results: [1] };
  assert.equal(animationTime([], 300), 0);
  assert.equal(animationTime([phase], 300), 0);
  assert.equal(animationTime([phase, move], 300), 300);
  assert.equal(animationTime([move, attack, phase], 300), 900);
  assert.equal(animationTime([coin, attack], 150), 750);
  assert.equal(animationTime([coin, attack], 0), 0);
});

test("lastId é o maior id, ou 0 sem eventos", () => {
  assert.equal(lastId([]), 0);
  assert.equal(
    lastId([
      { id: 7, type: "turn" },
      { id: 3, type: "phase" },
    ]),
    7,
  );
});
