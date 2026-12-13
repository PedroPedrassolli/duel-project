import { test } from "node:test";
import assert from "node:assert/strict";
import type { CardSummary } from "../catalog/cards.ts";
import type { FieldCard, Side } from "./api.ts";
import { terrainImage } from "./terrain.ts";

const side = (team: number, field_spell?: FieldCard): Side => ({
  team,
  lp: 8000,
  deck: 30,
  extra: 0,
  hand: [],
  monsters: [],
  spells: [],
  field_spell,
  grave: [],
  banished: [],
});
const card = (code: number, image?: number) =>
  ({ id: code, code, name: `Carta ${code}`, card_type: "Spell", image }) as CardSummary;
const cards = new Map([
  [22702055, card(22702055, 22702055)],
  [59197169, card(59197169, 59197169)],
  [1, card(1)],
]);

test("a Magia de Campo virada para cima de qualquer lado vira o fundo; a sua vem primeiro", () => {
  const umi = { code: 22702055, face_down: false, defense: false };
  const yami = { code: 59197169, face_down: false, defense: false };
  assert.equal(terrainImage([side(0), side(1, umi)], cards), 22702055);
  assert.equal(terrainImage([side(0, yami), side(1, umi)], cards), 59197169);
});

test("sem Magia de Campo, com ela virada para baixo ou sem imagem, o fundo é o de sempre", () => {
  assert.equal(terrainImage([side(0), side(1)], cards), undefined);
  assert.equal(
    terrainImage([side(0, { face_down: true, defense: false }), side(1)], cards),
    undefined,
  );
  assert.equal(
    terrainImage([side(0, { code: 22702055, face_down: true, defense: false }), side(1)], cards),
    undefined,
  );
  assert.equal(
    terrainImage([side(0, { code: 1, face_down: false, defense: false }), side(1)], cards),
    undefined,
  );
  assert.equal(
    terrainImage([side(0, { code: 7, face_down: false, defense: false }), side(1)], cards),
    undefined,
  );
});
