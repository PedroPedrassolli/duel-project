import { test } from "node:test";
import assert from "node:assert/strict";
import { combatResult, lastCombat } from "./combatSummary.ts";

const ATTACK = {
  id: 1,
  type: "attack",
  attacker: { code: 89631139, controller: 0, location: 4, sequence: 0 },
  target: { code: 46986414, controller: 1, location: 4, sequence: 2 },
};
const DESTROYED = {
  id: 2,
  type: "move",
  code: 46986414,
  reason: 0x1 | 0x20,
  from: { controller: 1, location: 4, sequence: 2 },
  to: { controller: 1, location: 0x10, sequence: 0 },
};
const DAMAGE = { id: 3, type: "lp", kind: "damage", team: 1, amount: 500 };

test("o resumo do combate junta quem atacou, quem foi destruído e o dano", () => {
  assert.deepEqual(lastCombat([ATTACK, DESTROYED, DAMAGE]), {
    attacker: 89631139,
    target: 46986414,
    destroyed: [46986414],
    damage: [{ team: 1, amount: 500 }],
    survived: undefined,
  });
});

test("ataque direto não tem alvo; destruição por efeito não conta como de batalha", () => {
  const direct = { ...ATTACK, target: null };
  const byEffect = { ...DESTROYED, reason: 0x1 | 0x40 };
  assert.deepEqual(lastCombat([direct, byEffect, { ...DAMAGE, amount: 3000 }]), {
    attacker: 89631139,
    target: null,
    destroyed: [],
    damage: [{ team: 1, amount: 3000 }],
    survived: undefined,
  });
});

test("o combate que não destrói ninguém guarda o aviso só até o ataque seguinte", () => {
  const held = { id: 4, type: "battle", codes: [46986414] };
  assert.deepEqual(lastCombat([ATTACK, held, DAMAGE])?.survived, held);
  assert.equal(lastCombat([ATTACK, held, { ...ATTACK, id: 5 }])?.survived, undefined);
});

test("PV pago ou recuperado não entra como dano do combate", () => {
  const cost = { id: 4, type: "lp", kind: "cost", team: 0, amount: 800 };
  const recover = { id: 5, type: "lp", kind: "recover", team: 1, amount: 1000 };
  assert.deepEqual(lastCombat([ATTACK, cost, recover])?.damage, []);
});

test("o resumo vale só para o último ataque e some quando a fase ou o turno muda", () => {
  const second = { ...ATTACK, id: 4, target: null };
  assert.deepEqual(lastCombat([ATTACK, DESTROYED, second])?.destroyed, []);
  assert.equal(lastCombat([ATTACK, DAMAGE, { id: 5, type: "phase", phase: 0x100 }]), undefined);
  assert.equal(lastCombat([ATTACK, { id: 6, type: "turn", team: 1 }]), undefined);
  assert.equal(lastCombat([]), undefined);
  assert.equal(lastCombat(undefined), undefined);
});

test("o resultado do combate cabe numa linha: quem caiu e quanto doeu", () => {
  const name = (code: number) => `Carta ${code}`;
  const who = (team: number) => (team === 0 ? "Você" : "Syrus");
  const combat = { attacker: 1, target: 2, destroyed: [2], damage: [{ team: 1, amount: 1100 }] };
  assert.equal(combatResult(combat, name, who), "Destruída: Carta 2. Syrus perdeu 1.100 PV.");
  const quiet = { attacker: 1, target: null, destroyed: [], damage: [] };
  assert.equal(combatResult(quiet, name, who), "Carta 1 atacou diretamente.");
  assert.equal(combatResult({ ...quiet, target: 2 }, name, who), "Carta 1 atacou Carta 2.");
  const held = "Nada foi destruído em batalha.";
  assert.equal(combatResult({ ...quiet, target: 2 }, name, who, held), held);
});
