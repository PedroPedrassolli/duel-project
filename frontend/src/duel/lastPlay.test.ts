import assert from "node:assert/strict";
import { test } from "node:test";
import { lastPlay, opponentMoveThisTurn } from "./lastPlay.ts";

const attack = {
  id: 4,
  type: "attack",
  attacker: { controller: 1, location: 4, sequence: 0, code: 222 },
  target: null,
};

test("pega a jogada mais recente do oponente, até o ataque", () => {
  const events = [
    { id: 1, type: "summon", controller: 1, code: 111, kind: "normal" },
    { id: 2, type: "lp", team: 0, kind: "damage", amount: 500 },
    attack,
    { id: 5, type: "chain", controller: 0, code: 333, link: 1 },
  ];
  assert.deepEqual(lastPlay(events, 0), { event: attack, code: 222 });
});

test("ignora as suas jogadas, as cartas baixadas sem nome e outros eventos", () => {
  const events = [
    { id: 1, type: "set", controller: 1, location: 8 },
    { id: 2, type: "summon", controller: 0, code: 111, kind: "normal" },
    { id: 3, type: "draw", team: 1, count: 1 },
  ];
  assert.equal(lastPlay(events, 0), null);
});

test("a magia ativada pelo oponente conta como lance", () => {
  const chain = { id: 7, type: "chain", controller: 0, code: 444, link: 1 };
  assert.deepEqual(lastPlay([chain], 1), { event: chain, code: 444 });
});

test("o lance do oponente neste turno vem com o lugar da carta no campo", () => {
  const turn = { id: 1, type: "turn", team: 1 };
  const set = { id: 2, type: "set", controller: 1, code: 0, location: 8, sequence: 3 };
  const summon = {
    id: 3,
    type: "summon",
    kind: "normal",
    controller: 1,
    code: 9,
    location: 4,
    sequence: 2,
  };
  assert.deepEqual(opponentMoveThisTurn([turn, set], 0), { event: set, place: "1-8-3" });
  assert.deepEqual(opponentMoveThisTurn([turn, set, summon], 0), { event: summon, place: "1-4-2" });
  assert.deepEqual(opponentMoveThisTurn([turn, attack], 0), { event: attack, place: "1-4-0" });
});

test("o lance do oponente pula as suas respostas e não volta a turnos anteriores", () => {
  const summon = {
    id: 1,
    type: "summon",
    kind: "normal",
    controller: 1,
    code: 9,
    location: 4,
    sequence: 2,
  };
  const mine = { id: 3, type: "chain", controller: 0, code: 5, location: 8, sequence: 0, link: 1 };
  const turn = { id: 2, type: "turn", team: 1 };
  assert.equal(opponentMoveThisTurn([summon, turn], 0), null);
  assert.deepEqual(opponentMoveThisTurn([turn, summon, mine], 0)?.place, "1-4-2");
  const fromHand = {
    id: 4,
    type: "chain",
    controller: 1,
    code: 7,
    location: 2,
    sequence: 0,
    link: 1,
  };
  assert.deepEqual(opponentMoveThisTurn([turn, fromHand], 0), {
    event: fromHand,
    place: undefined,
  });
});
