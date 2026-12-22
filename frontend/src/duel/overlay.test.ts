import { test } from "node:test";
import assert from "node:assert/strict";
import { attachedTo, materialCount, materialLabel } from "./overlay.ts";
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

test("o detalhe junta as matérias da carta escolhida, dos dois lados da mesa", () => {
  const side = (code: number, overlay?: number[]) =>
    ({ monsters: [null, { code, overlay, face_down: false, defense: false }] }) as unknown as Side;
  assert.deepEqual(attachedTo(1, [side(1, [2]), side(1, [3])]), [2, 3]);
  assert.deepEqual(attachedTo(1, [side(2, [3]), side(1)]), []);
});
