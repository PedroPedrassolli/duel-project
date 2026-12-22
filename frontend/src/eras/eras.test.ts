import { test } from "node:test";
import assert from "node:assert/strict";
import { eraBonus, erasBehind, groupByEra, isEra } from "./eras.ts";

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

test("separa os pacotes por época, na ordem das épocas; sem época, um grupo só, sem nome", () => {
  const pack = (id: number, era?: string) => ({ id, era });
  const names = (items: { id: number; era?: string }[]) =>
    groupByEra(items, (item) => item.era).map((group) => [
      group.name,
      group.items.map((item) => item.id),
    ]);

  assert.deepEqual(names([pack(1, "arcv"), pack(2, "gx"), pack(3, "arcv")]), [
    ["DM e GX", [2]],
    ["Arc-V", [1, 3]],
  ]);
  assert.deepEqual(names([pack(1), pack(2)]), [["", [1, 2]]]);
  assert.deepEqual(names([]), []);
});
