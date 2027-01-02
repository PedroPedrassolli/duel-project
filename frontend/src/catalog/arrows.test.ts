import assert from "node:assert/strict";
import { test } from "node:test";
import { ARROWS, arrowsText, arrowTurn, hasArrows } from "./arrows.ts";

const DECODE = 0x85;

test("as setas são ditas na ordem do relógio, com vírgula e 'e'", () => {
  assert.equal(arrowsText(DECODE), "cima, baixo à direita e baixo à esquerda");
  assert.equal(arrowsText(0x22), "direita e baixo");
  assert.equal(arrowsText(0x8), "esquerda");
  assert.equal(arrowsText(), "");
});

test("cada seta tem um número só dela e gira para o lado que diz", () => {
  assert.equal(
    ARROWS.reduce((sum, [bit]) => sum | bit, 0),
    0x1ef,
  );
  assert.deepEqual(
    ARROWS.map(([, right, up]) => arrowTurn(right, up)),
    [-90, 0, 0, 90, 90, 180, 180, -90],
  );
});

test("a carta passa quando tem todas as setas marcadas, mesmo com outras a mais", () => {
  assert.equal(hasArrows(DECODE, 0x80), true);
  assert.equal(hasArrows(DECODE, 0x81), true);
  assert.equal(hasArrows(DECODE, 0x82), false);
  assert.equal(hasArrows(undefined, 0x80), false);
  assert.equal(hasArrows(undefined, 0), true);
});
