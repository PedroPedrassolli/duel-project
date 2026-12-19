import assert from "node:assert/strict";
import { test } from "node:test";
import type { Side } from "./api.ts";
import { cardLinks } from "./links.ts";

const side = (team: number, changes: Partial<Side> = {}): Side => ({
  team,
  lp: 8000,
  deck: 30,
  extra: 0,
  hand: [],
  monsters: [null, null, null, null, null],
  spells: [null, null, null, null, null],
  grave: [],
  banished: [],
  ...changes,
});

test("a magia de equipar liga a zona dela ao monstro equipado, até do outro lado", () => {
  const equip = {
    code: 1,
    face_down: false,
    defense: false,
    links: [{ team: 1, zone: "monsters" as const, sequence: 2 }],
  };
  const sides = [side(0, { spells: [null, equip, null, null, null] }), side(1)];
  assert.deepEqual(cardLinks(sides), [{ from: "0-8-1", to: "1-4-2" }]);
});

test("um monstro com vários alvos gera uma ligação para cada um", () => {
  const monster = {
    code: 1,
    face_down: false,
    defense: false,
    links: [
      { team: 0, zone: "monsters" as const, sequence: 0 },
      { team: 1, zone: "spells" as const, sequence: 4 },
    ],
  };
  const sides = [side(0, { monsters: [null, null, null, null, monster] }), side(1)];
  assert.deepEqual(cardLinks(sides), [
    { from: "0-4-4", to: "0-4-0" },
    { from: "0-4-4", to: "1-8-4" },
  ]);
});

test("carta virada para baixo ou sem ligação não desenha nada", () => {
  const hidden = {
    face_down: true,
    defense: false,
    links: [{ team: 0, zone: "monsters" as const, sequence: 0 }],
  };
  const plain = { code: 2, face_down: false, defense: false };
  assert.deepEqual(cardLinks([side(0, { spells: [hidden, plain, null, null, null] })]), []);
});
