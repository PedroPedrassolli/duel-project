import { test } from "node:test";
import assert from "node:assert/strict";
import { fieldCards, levelLabel, materialCount, materialLabel } from "./overlay.ts";
import type { Side } from "./api.ts";

const card = (code: number, name: string, monster_types: string[] = []) => ({
  id: code,
  code,
  name,
  card_type: "Monster" as const,
  monster_types,
});
const UTOPIA = card(1, "Utopia", ["Xyz", "Effect"]);
const names = {
  cards: new Map([UTOPIA, card(2, "Zubaba"), card(3, "Gagaga")].map((item) => [item.code, item])),
  language: "pt" as const,
};

test("o Xyz com a face para cima mostra quantas matérias tem, mesmo sem nenhuma", () => {
  assert.equal(materialCount({ face_down: false, overlay: [2, 3] }, UTOPIA), 2);
  assert.equal(materialCount({ face_down: false }, UTOPIA), 0);
  assert.equal(materialCount({ face_down: true }, UTOPIA), undefined);
  assert.equal(materialCount({ face_down: false }, card(2, "Zubaba")), undefined);
});

test("o nome de cada matéria entra no texto da carta", () => {
  assert.equal(materialLabel([2, 3], names), "2 matérias Xyz: Zubaba e Gagaga");
  assert.equal(materialLabel([9], names), "1 matéria Xyz: Carta 9");
  assert.equal(materialLabel(undefined, names), "sem matéria Xyz");
});

test("o Xyz tem Classe e os outros monstros têm Nível", () => {
  assert.equal(levelLabel(6, UTOPIA), "Classe 6 agora");
  assert.equal(levelLabel(3, card(2, "Zubaba")), "Nível 3 agora");
});

test("o detalhe acha a carta escolhida nos dois lados da mesa, em qualquer zona", () => {
  const side = (monster: number, spell: number, field?: number) =>
    ({
      monsters: [null, { code: monster }],
      spells: [{ code: spell }, null],
      field_spell: field && { code: field },
    }) as unknown as Side;
  assert.deepEqual(fieldCards(1, [side(1, 2), side(3, 1, 1)]), [
    { code: 1 },
    { code: 1 },
    { code: 1 },
  ]);
  assert.deepEqual(fieldCards(9, [side(1, 2)]), []);
  assert.deepEqual(fieldCards(null, [side(1, 2)]), []);
});
