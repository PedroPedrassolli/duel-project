import { test } from "node:test";
import assert from "node:assert/strict";
import { eraBonus, erasBehind, isEra } from "./eras.ts";

test("conta quantas épocas o deck está atrás do rival; deck mais novo não perde nada", () => {
  assert.equal(erasBehind("gx", "arcv"), 3);
  assert.equal(erasBehind("zexal", "arcv"), 1);
  assert.equal(erasBehind("arcv", "5ds"), 0);
  assert.equal(erasBehind(undefined, "5ds"), 1);
});

test("cada época atrás soma metade do prêmio", () => {
  assert.equal(eraBonus(2250, 3), 3375);
  assert.equal(eraBonus(850, 1), 425);
  assert.equal(eraBonus(850, 0), 0);
});

test("só reconhece as épocas que existem", () => {
  assert.deepEqual(["gx", "5ds", "vrains", null].map(isEra), [true, true, false, false]);
});
