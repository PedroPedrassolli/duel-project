import { test } from "node:test";
import assert from "node:assert/strict";
import { effectReason } from "./effectReason.ts";

test("o efeito opcional diz em que fase e de onde a carta pode usar o efeito", () => {
  assert.equal(
    effectReason("Sapo Arbóreo (cemitério)", "standby"),
    "Na fase de Apoio, Sapo Arbóreo (cemitério) pode usar o efeito.",
  );
  assert.equal(
    effectReason("Mago Negro (sua mão)", "main1"),
    "Na fase Principal 1, Mago Negro (sua mão) pode usar o efeito.",
  );
  assert.equal(effectReason("Breaker", "end"), "Na fase Final, Breaker pode usar o efeito.");
  assert.equal(effectReason("Breaker", undefined), "Breaker pode usar o efeito agora.");
});
