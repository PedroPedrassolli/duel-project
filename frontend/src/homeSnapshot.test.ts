import { test } from "node:test";
import assert from "node:assert/strict";
import { parseHomeSnapshot, SNAPSHOT_MAX_AGE_MS } from "./homeSnapshot.ts";

const NOW = Date.UTC(2026, 11, 13, 12);
const snapshot = { user: 1, nickname: "JadenYuki", savedAt: NOW - 1000, characters: [] };

test("o resumo guardado volta igual enquanto tem menos de 14 dias", () => {
  assert.deepEqual(parseHomeSnapshot(JSON.stringify(snapshot), NOW), snapshot);
  const old = { ...snapshot, savedAt: NOW - SNAPSHOT_MAX_AGE_MS };
  assert.equal(parseHomeSnapshot(JSON.stringify(old), NOW), null);
});

test("sem resumo, com texto estragado ou num formato antigo, a tela espera a API", () => {
  assert.equal(parseHomeSnapshot(null, NOW), null);
  assert.equal(parseHomeSnapshot("{", NOW), null);
  assert.equal(parseHomeSnapshot("[]", NOW), null);
  for (const broken of [
    { ...snapshot, user: "1" },
    { ...snapshot, nickname: null },
    { ...snapshot, characters: {} },
    { ...snapshot, savedAt: undefined },
  ]) {
    assert.equal(parseHomeSnapshot(JSON.stringify(broken), NOW), null);
  }
});
