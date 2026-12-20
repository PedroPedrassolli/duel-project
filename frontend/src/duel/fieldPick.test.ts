import { test } from "node:test";
import assert from "node:assert/strict";
import { pickIndexAt, withPick } from "./fieldPick.ts";

const TRIBUTE = {
  type: "select_tribute",
  player: 0,
  min: 1,
  max: 2,
  cards: [
    { code: 46986414, controller: 0, location: 4, sequence: 0 },
    { code: 89631139, controller: 0, location: 4, sequence: 3 },
  ],
};

test("a carta tocada na mesa vira o índice da carta na escolha", () => {
  assert.equal(pickIndexAt(TRIBUTE, "0-4-3"), 1);
  assert.equal(pickIndexAt(TRIBUTE, "0-4-1"), -1);
  assert.equal(pickIndexAt({ ...TRIBUTE, type: "select_idlecmd" }, "0-4-3"), -1);
  assert.equal(pickIndexAt(undefined, "0-4-3"), -1);
});

test("tocar marca a carta: troca quando é uma só, soma quando são várias", () => {
  assert.deepEqual(withPick([0], 1, true), [1]);
  assert.deepEqual(withPick([0], 1, false), [0, 1]);
  assert.deepEqual(withPick([0, 1], 1, false), [0, 1]);
  assert.deepEqual(withPick([0], -1, false), [0]);
});
