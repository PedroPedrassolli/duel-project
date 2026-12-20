import { test } from "node:test";
import assert from "node:assert/strict";
import { normalSummonNote } from "./normalSummon.ts";

const idle = { type: "select_idlecmd", player: 0 };
const turn = { id: 1, type: "turn", team: 0 };

test("na fase principal, a Invocação normal fica livre até você invocar ou baixar um monstro", () => {
  assert.equal(normalSummonNote(idle, [turn], 0), "Invocação normal: livre.");
  const summon = { id: 2, type: "summon", kind: "normal", controller: 0, code: 1, location: 4 };
  assert.equal(normalSummonNote(idle, [turn, summon], 0), "Invocação normal: já usada.");
  const set = { id: 2, type: "set", controller: 0, code: 1, location: 4 };
  assert.equal(normalSummonNote(idle, [turn, set], 0), "Invocação normal: já usada.");
});

test("Invocação-Especial, virar, baixar magia e o que o oponente faz não gastam a sua", () => {
  const others = [
    { id: 2, type: "summon", kind: "special", controller: 0, code: 1, location: 4 },
    { id: 3, type: "summon", kind: "flip", controller: 0, code: 1, location: 4 },
    { id: 4, type: "set", controller: 0, code: 2, location: 8 },
    { id: 5, type: "summon", kind: "normal", controller: 1, code: 1, location: 4 },
  ];
  assert.equal(normalSummonNote(idle, [turn, ...others], 0), "Invocação normal: livre.");
});

test("o que foi usado no turno anterior não conta", () => {
  const summon = { id: 2, type: "summon", kind: "normal", controller: 0, code: 1, location: 4 };
  const next = [turn, summon, { id: 3, type: "turn", team: 1 }, { id: 4, type: "turn", team: 0 }];
  assert.equal(normalSummonNote(idle, next, 0), "Invocação normal: livre.");
});

test("fora da fase principal ou sem o começo do turno no histórico, não diz nada", () => {
  assert.equal(normalSummonNote({ type: "select_battlecmd", player: 0 }, [turn], 0), undefined);
  assert.equal(normalSummonNote(undefined, [turn], 0), undefined);
  assert.equal(normalSummonNote(idle, [], 0), undefined);
  assert.equal(normalSummonNote(idle, undefined, 0), undefined);
});
