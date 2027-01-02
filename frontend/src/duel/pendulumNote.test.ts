import assert from "node:assert/strict";
import { test } from "node:test";
import type { CardSummary } from "../catalog/api.ts";
import type { FieldCard, Side, View } from "./api.ts";
import { pendulumNote } from "./pendulumNote.ts";

const ODD_EYES = 16178681;
const DECODE = 1861629;
const GADGET = 645087;
const CARDS = new Map<number, CardSummary>(
  [
    { code: ODD_EYES, name: "Odd-Eyes", level: 7 },
    { code: DECODE, name: "Decode Talker", link: 3, arrows: 0x85 },
    { code: GADGET, name: "Cyberse Gadget", level: 4 },
  ].map((card) => [card.code, { id: card.code, ...card }]),
);
const IDLE = { type: "select_idlecmd", player: 0 };
const NOTE = "Pêndulo do Extra sem zona adicional nem seta livre.";

const card = (code: number, more: Partial<FieldCard> = {}): FieldCard => ({
  code,
  face_down: false,
  defense: false,
  ...more,
});

function side(team: number, monsters: Record<number, FieldCard>, scales: number[] = []): Side {
  const [left, right] = scales;
  const spell = (scale?: number) => (scale === undefined ? null : card(1, { scale }));
  return {
    team,
    lp: 8000,
    deck: 30,
    extra: 1,
    hand: [],
    monsters: Array.from({ length: 7 }, (_, zone) => monsters[zone] ?? null),
    spells: [spell(left), null, null, null, spell(right)],
    grave: [],
    banished: [],
    extra_cards: [{ code: ODD_EYES, up: true }],
  };
}

const view = (mine: Side, theirs = side(1, {}), links = true): View => ({
  you: 0,
  links,
  pendulum: true,
  turn: 3,
  turn_team: 0,
  sides: [mine, theirs],
});

const note = (shown: View, prompt = IDLE) => pendulumNote(prompt, shown, CARDS);

test("sem zona adicional nem seta livre, o Pêndulo do Extra diz por que não entra", () => {
  const full = view(side(0, { 6: card(GADGET) }, [8, 1]));
  assert.equal(note(full), NOTE);
  const taken = view(side(0, {}, [1, 8]), side(1, { 5: card(GADGET), 6: card(GADGET) }));
  assert.equal(note(taken), NOTE);
});

test("com zona adicional livre ou com zona que um Link aponta, não há o que avisar", () => {
  assert.equal(note(view(side(0, {}, [1, 8]))), undefined);
  assert.equal(note(view(side(0, {}, [1, 8]), side(1, { 5: card(GADGET) }))), undefined);
  assert.equal(note(view(side(0, { 5: card(DECODE) }, [1, 8]))), undefined);
  const pointedTaken = { 0: card(GADGET), 2: card(GADGET), 5: card(DECODE) };
  assert.equal(note(view(side(0, pointedTaken, [1, 8]))), NOTE);
});

test("só avisa na sua fase principal, com as duas escalas e um Pêndulo que caiba nelas", () => {
  const blocked = { 6: card(GADGET) };
  assert.equal(note(view(side(0, blocked, [1]))), undefined);
  assert.equal(note(view(side(0, blocked, [1, 7]))), undefined);
  assert.equal(note(view(side(0, blocked, [1, 8]), undefined, false)), undefined);
  const battle = { type: "select_battlecmd", player: 0 };
  assert.equal(note(view(side(0, blocked, [1, 8])), battle), undefined);
});
