import { test } from "node:test";
import assert from "node:assert/strict";
import {
  announceOptions,
  declaredLabels,
  freeZones,
  matchParts,
  opponentShownCodes,
  searchCards,
} from "./announce.ts";

test("as zonas livres saem do flag, dos dois lados, com o nome de cada uma", () => {
  const flag = 0xffffffff & ~(1 << 2) & ~(1 << 29);
  const zones = freeZones({ type: "select_disfield", player: 1, count: 1, flag });
  assert.deepEqual(zones, [
    { player: 1, location: 4, sequence: 2, label: "Sua zona de monstro, 3ª da esquerda" },
    { player: 0, location: 8, sequence: 5, label: "Zona de campo do oponente" },
  ]);
  const all = freeZones({ type: "select_place", player: 0, count: 1, flag: 0 });
  assert.equal(all.length, 24, "11 zonas de cada lado e as duas extras, que são dos dois");
});

test("o anúncio de tipo e de atributo só mostra o que a engine deixa", () => {
  const races = announceOptions({
    type: "announce_race",
    player: 0,
    count: 1,
    available: 0x1 | 0x2000,
  });
  assert.deepEqual(races, [
    { bit: 0x1, label: "Guerreiro" },
    { bit: 0x2000, label: "Dragão" },
  ]);
  const attributes = announceOptions({
    type: "announce_attrib",
    player: 0,
    count: 1,
    available: 0x20,
  });
  assert.deepEqual(attributes, [{ bit: 0x20, label: "TREVAS" }]);
});

test("a busca do nome ignora acento e caixa e põe primeiro o nome que começa igual", () => {
  const cards = [
    { id: 1, code: 10, name: "Blue-Eyes White Dragon", name_pt: "Dragão Branco de Olhos Azuis" },
    { id: 2, code: 20, name: "Dragon Capture Jar", name_pt: "Jarro de Captura de Dragões" },
    { id: 3, name: "Sem código" },
  ];
  const codes = (query: string, language: "pt" | "en") =>
    searchCards(cards, query, language).map((card) => card.code);
  assert.deepEqual(codes("drag", "pt"), [10, 20]);
  assert.deepEqual(codes("drag", "en"), [20, 10]);
  assert.deepEqual(codes("DRAGOES", "pt"), [20]);
  assert.deepEqual(codes("dr", "pt"), [10, 20]);
  assert.deepEqual(searchCards(cards, "d", "pt"), []);
});

test("o Tipo e o Atributo declarados viram os nomes em português (GXP-236)", () => {
  assert.deepEqual(declaredLabels("race", 0x1 | 0x2000), ["Guerreiro", "Dragão"]);
  assert.deepEqual(declaredLabels("attribute", 0x20), ["TREVAS"]);
  assert.deepEqual(declaredLabels("attribute", 0), []);
});

test("na busca do nome, as cartas que o oponente já mostrou vêm primeiro", () => {
  const cards = [
    { id: 1, code: 10, name: "Blue-Eyes White Dragon", name_pt: "Dragão Branco de Olhos Azuis" },
    { id: 2, code: 20, name: "Dragon Capture Jar", name_pt: "Jarro de Captura de Dragões" },
  ];
  const codes = searchCards(cards, "drag", "pt", new Set([20])).map((card) => card.code);
  assert.deepEqual(codes, [20, 10]);
});

test("o trecho digitado é achado no nome sem olhar acento nem caixa", () => {
  assert.deepEqual(matchParts("Jarro de Captura de Dragões", "DRAGOES"), [
    "Jarro de Captura de ",
    "Dragões",
    "",
  ]);
  assert.deepEqual(matchParts("Mago Negro", "mago"), ["", "Mago", " Negro"]);
  assert.deepEqual(matchParts("Mago Negro", "neg"), ["Mago ", "Neg", "ro"]);
  assert.equal(matchParts("Mago Negro", "zzz"), null);
  assert.equal(matchParts("Mago Negro", "  "), null);
});

test("o que o oponente mostrou: campo virado para cima, cemitério, banidas e lances", () => {
  const up = (code: number) => ({ code, face_down: false, defense: false });
  const empty = { lp: 8000, deck: 30, extra: 0, hand: [], grave: [], banished: [] };
  const sides = [
    { ...empty, team: 0, monsters: [up(1)], spells: [], grave: [{ code: 2 }] },
    {
      ...empty,
      team: 1,
      monsters: [up(3), { code: 4, face_down: true, defense: true }, null],
      spells: [up(5)],
      grave: [{ code: 6 }, { code: 0 }],
      banished: [{ code: 7 }, {}],
    },
  ];
  const events = [
    { id: 1, type: "summon", controller: 1, code: 8 },
    { id: 2, type: "chain", controller: 0, code: 9 },
    {
      id: 3,
      type: "reveal",
      cards: [
        { code: 11, controller: 1 },
        { code: 12, controller: 0 },
      ],
    },
  ];
  const shown = opponentShownCodes(sides, 0, events);
  assert.deepEqual(
    [...shown].sort((a, b) => a - b),
    [3, 5, 6, 7, 8, 11],
  );
});
