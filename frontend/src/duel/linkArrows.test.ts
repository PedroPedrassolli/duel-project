import assert from "node:assert/strict";
import { test } from "node:test";
import type { CardSummary } from "../catalog/api.ts";
import type { FieldCard, Side } from "./api.ts";
import {
  arrowsText,
  linksOn,
  linkZoneScore,
  pointedText,
  pointedZones,
  sameZone,
  targetOf,
} from "./linkArrows.ts";

const DECODE = 1861629;
const BORRELOAD = 31833038;
const FIREWALL = 5043010;
const GADGET = 645087;
const CARDS = new Map<number, CardSummary>(
  [
    { code: DECODE, name: "Decode Talker", link: 3, arrows: 0x85 },
    { code: BORRELOAD, name: "Borreload Dragon", link: 4, arrows: 0x2d },
    { code: FIREWALL, name: "Firewall Dragon", link: 4, arrows: 0xaa },
    { code: GADGET, name: "Cyberse Gadget" },
  ].map((card) => [card.code, { id: card.code, ...card }]),
);

const card = (code: number, more: Partial<FieldCard> = {}): FieldCard => ({
  code,
  face_down: false,
  defense: false,
  ...more,
});

const side = (team: number, monsters: Record<number, FieldCard> = {}): Side => ({
  team,
  lp: 8000,
  deck: 30,
  extra: 0,
  hand: [],
  monsters: Array.from({ length: 7 }, (_, zone) => monsters[zone] ?? null),
  spells: [null, null, null, null, null],
  grave: [],
  banished: [],
});

test("da zona extra da esquerda, as setas caem na 1ª e na 3ª zona e na frente do rival", () => {
  const link = { arrows: 0x85, team: 0, sequence: 5 };
  assert.equal(targetOf(link, 0, 1), "1-4-3");
  assert.equal(targetOf(link, -1, -1), "0-4-0");
  assert.equal(targetOf(link, 1, -1), "0-4-2");
  assert.equal(targetOf(link, 1, 0), undefined, "ao lado da zona extra não há zona");
});

test("da zona comum, a seta para cima chega à zona extra e a de fora da mesa não chega a nada", () => {
  assert.equal(targetOf({ arrows: 0x80, team: 0, sequence: 1 }, 0, 1), "0-4-5");
  assert.equal(targetOf({ arrows: 0x80, team: 0, sequence: 2 }, 0, 1), undefined);
  assert.equal(targetOf({ arrows: 0x8, team: 0, sequence: 0 }, -1, 0), undefined);
});

test("a mesma zona extra tem um nome para cada lado", () => {
  assert.equal(sameZone("0-4-5"), "1-4-6");
  assert.equal(sameZone("1-4-6"), "0-4-5");
  assert.equal(sameZone("0-4-2"), undefined);
});

test("as setas do rival marcam a mesa de cabeça para baixo, com a cor dele", () => {
  const links = linksOn([side(0), side(1, { 5: card(BORRELOAD) })], CARDS);
  const zones = pointedZones(links, 0);
  assert.deepEqual([...zones.keys()].sort(), ["1-4-0", "1-4-2"]);
  assert.deepEqual(zones.get("1-4-0"), [{ right: -1, up: -1, mine: false }]);
});

test("Link virado para baixo não aponta para nada", () => {
  assert.deepEqual(linksOn([side(0, { 5: card(DECODE, { face_down: true }) })], CARDS), []);
});

test("o detalhe diz para quem o Link aponta e quantas zonas estão vazias", () => {
  const sides = [side(0, { 0: card(GADGET), 5: card(DECODE) }), side(1)];
  const name = (code: number) => CARDS.get(code)?.name ?? "";
  assert.deepEqual(pointedText(DECODE, sides, CARDS, name), ["Cyberse Gadget e 2 zonas vazias"]);
  assert.deepEqual(pointedText(GADGET, sides, CARDS, name), []);
  assert.deepEqual(
    pointedText(
      DECODE,
      [side(0, { 5: card(DECODE) }), side(1, { 3: card(0, { face_down: true }) })],
      CARDS,
      name,
    ),
    ["carta virada para baixo e 2 zonas vazias"],
  );
});

test("a zona sugerida para um Link é a que aponta para mais zonas suas livres", () => {
  const score = linkZoneScore([side(0, { 4: card(GADGET) }), side(1)], CARDS, CARDS.get(DECODE));
  assert.ok(score({ player: 0, sequence: 5 }) > score({ player: 0, sequence: 6 }));
});

test("monstro comum vai para onde um Link seu aponta e foge de onde o do rival aponta", () => {
  const sides = [side(0, { 5: card(FIREWALL) }), side(1, { 1: card(FIREWALL) })];
  const score = linkZoneScore(sides, CARDS, CARDS.get(GADGET));
  assert.equal(score({ player: 0, sequence: 1 }), 2);
  assert.equal(score({ player: 0, sequence: 2 }), 0);
});

test("as setas têm nome falado", () => {
  assert.equal(arrowsText(0x85), "cima, baixo à direita e baixo à esquerda");
  assert.equal(arrowsText(0x2), "baixo");
  assert.equal(arrowsText(), "");
});
