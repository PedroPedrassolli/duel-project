import { test } from "node:test";
import assert from "node:assert/strict";
import {
  eraBonus,
  eraLimitProblem,
  eraLimitText,
  erasBehind,
  fitsEraLimit,
  groupByEra,
  hasEras,
  isEra,
} from "./eras.ts";

test("conta quantas épocas o deck está atrás do rival; deck mais novo não perde nada", () => {
  assert.equal(erasBehind("gx", "arcv"), 3);
  assert.equal(erasBehind("zexal", "arcv"), 1);
  assert.equal(erasBehind("arcv", "5ds"), 0);
  assert.equal(erasBehind(undefined, "5ds"), 1);
});

test("as abas de época só aparecem quando o catálogo diz a época das cartas", () => {
  assert.equal(hasEras([{ id: 1, name: "Kuriboh", era: "gx" }]), true);
  assert.equal(hasEras([{ id: 1, name: "Kuriboh" }]), false);
});

test("cada época atrás soma ao prêmio a parte que o admin escolheu", () => {
  assert.equal(eraBonus(2250, 3, 50), 3375);
  assert.equal(eraBonus(850, 1, 20), 170);
  assert.equal(eraBonus(850, 0, 50), 0);
  assert.equal(eraBonus(850, 1), 0);
});

test("o limite de época aceita o deck da época escolhida e os mais velhos; sem limite, todos", () => {
  const decks = ["gx", "5ds", "zexal", "arcv", undefined];
  const fits = (limit: "gx" | "zexal" | null) => decks.map((deck) => fitsEraLimit(deck, limit));
  assert.deepEqual(fits("gx"), [true, false, false, false, true]);
  assert.deepEqual(fits("zexal"), [true, true, true, false, true]);
  assert.deepEqual(fits(null), [true, true, true, true, true]);
});

test("a sala diz o limite, e o deck que passa dele diz por quê", () => {
  assert.equal(eraLimitText("gx"), "Decks só de DM e GX");
  assert.equal(eraLimitText("5ds"), "Decks até o 5D's");
  assert.equal(
    eraLimitProblem("zexal", "5ds"),
    "Este deck tem carta do ZEXAL, e a sala só aceita até o 5D's.",
  );
  assert.equal(
    eraLimitProblem("5ds", "gx"),
    "Este deck tem carta do 5D's, e a sala só aceita DM e GX.",
  );
  assert.equal(eraLimitProblem("5ds", "5ds"), undefined);
  assert.equal(eraLimitProblem("arcv", null), undefined);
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
