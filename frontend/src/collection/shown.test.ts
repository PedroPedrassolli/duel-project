import { test } from "node:test";
import assert from "node:assert/strict";
import { SHOWN, shownFromQuery } from "./shown.ts";

const from = (query: string) => shownFromQuery(new URLSearchParams(query));

test("o endereço diz quais cartas mostrar, e o que ele não conhece vira Tenho", () => {
  assert.equal(from("ver=todas"), "todas");
  assert.equal(from("ver=faltam"), "faltam");
  assert.equal(from(""), "");
  assert.equal(from("ver=toString"), "");
});

test("Tenho, Faltam e Todas separam as cartas que a pessoa tem", () => {
  const kept = (shown: keyof typeof SHOWN) => [true, false].filter(SHOWN[shown].keep);
  assert.deepEqual(kept(""), [true]);
  assert.deepEqual(kept("faltam"), [false]);
  assert.deepEqual(kept("todas"), [true, false]);
});
