import assert from "node:assert/strict";
import { test } from "node:test";
import { FULL_LP, initial, lpPercent } from "./lpGauge.ts";

test("a barra de PV mostra a parte que sobra dos 8000 do começo", () => {
  assert.equal(FULL_LP, 8000);
  assert.equal(lpPercent(8000), 100);
  assert.equal(lpPercent(6500), 81.25);
  assert.equal(lpPercent(4001), 50.01);
  assert.equal(lpPercent(1), 0.01);
  assert.equal(lpPercent(0), 0);
});

test("PV negativo fica vazio e acima de 8000 fica cheio", () => {
  assert.equal(lpPercent(-300), 0);
  assert.equal(lpPercent(12_000), 100);
});

test("o retrato sem imagem mostra a primeira letra do apelido", () => {
  assert.equal(initial("JadenYuki"), "J");
  assert.equal(initial("  syrus"), "S");
  assert.equal(initial("élio"), "É");
  assert.equal(initial("🃏Duelista"), "🃏");
  assert.equal(initial(""), "?");
});
