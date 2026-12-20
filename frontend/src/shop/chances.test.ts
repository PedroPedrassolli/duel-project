import assert from "node:assert/strict";
import { test } from "node:test";
import { chances } from "./chances.ts";

test("os pesos viram a chance de cada carta e a da última carta do pacote", () => {
  const result = chances({ common: 75, rare: 18, super_rare: 5, ultra_rare: 2 });

  assert.equal(result.total, 100);
  assert.deepEqual(result.card, ["Comum 75%", "Rara 18%", "Super rara 5%", "Ultra rara 2%"]);
  assert.deepEqual(result.last, ["Rara 72%", "Super rara 20%", "Ultra rara 8%"]);
  assert.deepEqual(result.cardRows[1], { label: "Rara", percent: "18%" });
  assert.deepEqual(result.lastRows, [
    { label: "Rara", percent: "72%" },
    { label: "Super rara", percent: "20%" },
    { label: "Ultra rara", percent: "8%" },
  ]);
  assert.deepEqual(chances({ common: 100, rare: 0, super_rare: 0, ultra_rare: 0 }).last, [
    "Rara 0%",
    "Super rara 0%",
    "Ultra rara 0%",
  ]);
});
