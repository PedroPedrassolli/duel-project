import assert from "node:assert/strict";
import { test } from "node:test";
import type { CardSummary } from "../catalog/api.ts";
import type { BuiltDeck } from "./api.ts";
import { buildNotes } from "./buildNotes.ts";

const card = (id: number, name: string, name_pt: string) =>
  [id, { id, name, name_pt } as CardSummary] as const;
const cards = new Map([
  card(1, "Dark Paladin", "Paladino Negro"),
  card(2, "Buster Blader", "Caçador de Dragões"),
  card(3, "Dark Magician", "Mago Negro"),
]);
const built = (changes: Partial<BuiltDeck>, main = 40): BuiltDeck => ({
  cards: [{ card_id: 9, section: "main", quantity: main, destiny: false }],
  matching: 20,
  weak: false,
  stuck: [],
  missing: [],
  ...changes,
});
const notes = (changes: Partial<BuiltDeck>, main?: number) =>
  buildNotes(built(changes, main), cards, "pt", "Paladino Negro");

test("o deck bom não leva aviso", () => {
  assert.deepEqual(notes({}), []);
  assert.deepEqual(notes({ matching: 10 }), []);
});

test("diz as cartas que faltam e quem depende delas, no idioma do jogador", () => {
  assert.deepEqual(notes({ stuck: [1], missing: [2] }), [
    "Falta na sua coleção: Caçador de Dragões. Paladino Negro depende disso para funcionar.",
  ]);
  assert.deepEqual(
    buildNotes(built({ stuck: [1], missing: [2, 3] }), cards, "en", "Dark Paladin"),
    [
      "Faltam na sua coleção: Buster Blader e Dark Magician. Dark Paladin depende disso para funcionar.",
    ],
  );
  assert.deepEqual(notes({ stuck: [1] }), [
    "Suas cartas ainda não têm o que Paladino Negro pede para funcionar.",
  ]);
});

test("avisa quando a coleção não dá um deck inteiro ou forte", () => {
  assert.deepEqual(notes({ weak: true }, 9), [
    "Suas cartas só dão para 9 das 40 do Main Deck.",
    "Este deck ainda sai fraco. Abra mais pacotes e monte de novo.",
  ]);
});

test("conta quantas cartas combinam quando são poucas", () => {
  assert.deepEqual(notes({ matching: 0 }), [
    "Nenhuma outra carta do deck combina com Paladino Negro. As outras são as melhores que você tem para completar.",
  ]);
  assert.deepEqual(notes({ matching: 1 }), [
    "Só 1 carta do deck combina com Paladino Negro. As outras são as melhores que você tem para completar.",
  ]);
  assert.deepEqual(notes({ matching: 6 }), [
    "Só 6 cartas do deck combinam com Paladino Negro. As outras são as melhores que você tem para completar.",
  ]);
});
