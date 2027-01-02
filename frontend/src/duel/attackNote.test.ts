import { test } from "node:test";
import assert from "node:assert/strict";
import type { CardSummary } from "../catalog/api.ts";
import type { View } from "./api.ts";
import { attackNote } from "./attackNote.ts";

const PARTNAGA = 69211541;
const GRAVITY_BIND = 85742772;
const names = {
  cards: new Map([
    [PARTNAGA, { id: 1, name: "Performapal Partnaga" } as CardSummary],
    [GRAVITY_BIND, { id: 2, name: "Gravity Bind", name_pt: "Ligação da Gravidade" } as CardSummary],
  ]),
  language: "pt" as const,
};
const CAN = { type: "select_battlecmd", player: 0, attackable: [{ code: 1 }] };
const NOBODY = { ...CAN, attackable: [] };

function view(blockers: (number | undefined)[], prompt: View["prompt"]): View {
  const mine = {
    monsters: [null, ...blockers.map((cannot_attack) => ({ code: 1, cannot_attack }))],
  };
  return { you: 0, turn: 3, turn_team: 0, sides: [mine, { monsters: [] }] as never, prompt };
}

test("sem ataque possível, a frase diz qual carta impede (report 22)", () => {
  assert.equal(
    attackNote(view([PARTNAGA, PARTNAGA, undefined], NOBODY), names),
    "Ataque impedido por Performapal Partnaga.",
  );
  assert.equal(
    attackNote(view([PARTNAGA, GRAVITY_BIND], NOBODY), names),
    "Ataque impedido por Performapal Partnaga e Ligação da Gravidade.",
  );
});

test("quando só alguns estão presos, a frase diz quantos", () => {
  assert.equal(
    attackNote(view([PARTNAGA, undefined], CAN), names),
    "Ataque de 1 monstro seu impedido por Performapal Partnaga.",
  );
  assert.equal(
    attackNote(view([PARTNAGA, PARTNAGA, undefined], CAN), names),
    "Ataque de 2 monstros seus impedido por Performapal Partnaga.",
  );
});

test("sem carta culpada, só avisa quando ninguém pode atacar", () => {
  assert.equal(
    attackNote(view([undefined], NOBODY), names),
    "Nenhum monstro seu pode atacar agora.",
  );
  assert.equal(attackNote(view([undefined], CAN), names), undefined);
  assert.equal(attackNote(view([], { type: "select_idlecmd", player: 0 }), names), undefined);
});
