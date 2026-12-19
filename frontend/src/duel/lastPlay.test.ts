import assert from "node:assert/strict";
import { test } from "node:test";
import { lastPlay } from "./lastPlay.ts";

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
