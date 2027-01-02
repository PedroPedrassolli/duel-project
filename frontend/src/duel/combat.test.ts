import assert from "node:assert/strict";
import { test } from "node:test";
import { combatPreview, saveAttacker, savedAttacker } from "./combat.ts";

const card = (stats: { atk?: number; def?: number; defense?: boolean; face_down?: boolean }) => ({
  code: 1,
  face_down: false,
  defense: false,
  ...stats,
});

test("contra monstro em ataque: destrói, empata ou perde, com o dano", () => {
  const attacker = card({ atk: 2500 });
  assert.equal(
    combatPreview(attacker, card({ atk: 2000 })),
    "Seu 2500 contra ATK 2000: ele é destruído e o oponente perde 500 PV.",
  );
  assert.equal(
    combatPreview(attacker, card({ atk: 2500 })),
    "Seu 2500 empata com o ATK 2500: os dois são destruídos.",
  );
  assert.equal(
    combatPreview(attacker, card({ atk: 3000 })),
    "Seu 2500 contra ATK 3000: o seu é destruído e você perde 500 PV.",
  );
});

test("dois monstros com 0 de ATK empatam sem destruir ninguém, como na engine", () => {
  assert.equal(
    combatPreview(card({ atk: 0 }), card({ atk: 0 })),
    "Seu 0 empata com o ATK 0: nada é destruído.",
  );
});

test("contra monstro em defesa: passa sem dano, empata ou o atacante leva o dano", () => {
  const attacker = card({ atk: 1800 });
  assert.equal(
    combatPreview(attacker, card({ atk: 0, def: 1200, defense: true })),
    "Seu 1800 passa a DEF 1200: ele é destruído, sem dano.",
  );
  assert.equal(
    combatPreview(attacker, card({ atk: 0, def: 1800, defense: true })),
    "Seu 1800 empata com a DEF 1800: nada é destruído.",
  );
  assert.equal(
    combatPreview(attacker, card({ atk: 0, def: 2000, defense: true })),
    "Seu 1800 não passa a DEF 2000: você perde 200 PV.",
  );
});

test("monstro protegido por efeito não aparece como destruído (report 21)", () => {
  const golem = card({ atk: 3000 });
  const target = { target_survives: true };
  const attacker = { attacker_survives: true };
  assert.equal(
    combatPreview(golem, card({ atk: 500, def: 1200, defense: true }), target),
    "Seu 3000 passa a DEF 1200, mas um efeito protege o monstro: nada é destruído.",
  );
  assert.equal(
    combatPreview(golem, card({ atk: 500 }), target),
    "Seu 3000 contra ATK 500: um efeito protege o monstro, que não é destruído, e o oponente perde 2500 PV.",
  );
  assert.equal(
    combatPreview(card({ atk: 300 }), golem, attacker),
    "Seu 300 contra ATK 3000: um efeito protege o seu, que não é destruído, e você perde 2700 PV.",
  );
});

test("a proteção não muda o combate em que ela não faz diferença", () => {
  const both = { target_survives: true, attacker_survives: true };
  assert.equal(
    combatPreview(card({ atk: 1200 }), card({ atk: 500, def: 1200, defense: true }), both),
    "Seu 1200 empata com a DEF 1200: nada é destruído.",
  );
  assert.equal(
    combatPreview(card({ atk: 1000 }), card({ atk: 500, def: 1200, defense: true }), both),
    "Seu 1000 não passa a DEF 1200: você perde 200 PV.",
  );
  assert.equal(
    combatPreview(card({ atk: 2000 }), card({ atk: 500 }), { attacker_survives: true }),
    "Seu 2000 contra ATK 500: ele é destruído e o oponente perde 1500 PV.",
  );
  assert.equal(
    combatPreview(card({ atk: 500 }), card({ atk: 2000 }), { target_survives: true }),
    "Seu 500 contra ATK 2000: o seu é destruído e você perde 1500 PV.",
  );
});

test("no empate de ATK, só cai quem não está protegido", () => {
  const tie = (shields: object) =>
    combatPreview(card({ atk: 2000 }), card({ atk: 2000 }), shields)?.replace(/^.*: /, "");
  assert.equal(
    tie({ target_survives: true }),
    "só o seu é destruído, porque um efeito protege o dele.",
  );
  assert.equal(
    tie({ attacker_survives: true }),
    "só o dele é destruído, porque um efeito protege o seu.",
  );
  assert.equal(
    tie({ target_survives: true, attacker_survives: true }),
    "um efeito protege os dois e nada é destruído.",
  );
});

test("contra um Link a conta é só de ATK, porque ele não tem DEF", () => {
  const link = { code: 2, face_down: false, defense: false, atk: 2300 };
  const attacker = { code: 1, face_down: false, defense: false, atk: 2500, def: 0 };
  assert.equal(
    combatPreview(attacker, link),
    "Seu 2500 contra ATK 2300: ele é destruído e o oponente perde 200 PV.",
  );
});

test("virado para baixo não revela a DEF, e sem atacante ou alvo não há prévia", () => {
  assert.equal(
    combatPreview(card({ atk: 1000 }), { face_down: true, defense: true }),
    "Está virado para baixo: o resultado depende da DEF dele.",
  );
  assert.equal(combatPreview(undefined, card({ atk: 1 })), null);
  assert.equal(combatPreview(card({ atk: 1 }), null), null);
  assert.equal(
    combatPreview(
      card({ atk: 1000 }),
      card({ atk: 500, def: 200, defense: true, face_down: true }),
    ),
    "Está virado para baixo: o resultado depende da DEF dele.",
  );
});

test("o atacante escolhido fica guardado por duelo e o que não é zona válida é ignorado", () => {
  const store = new Map<string, string>();
  Object.assign(globalThis, {
    sessionStorage: {
      getItem: (key: string) => store.get(key) ?? null,
      setItem: (key: string, value: string) => store.set(key, value),
    },
  });
  saveAttacker("5", { controller: 0, sequence: 2 });
  assert.deepEqual(savedAttacker("5"), { controller: 0, sequence: 2 });
  assert.equal(savedAttacker("6"), null);
  store.set("gx-atacante-7", "{quebrado");
  store.set("gx-atacante-8", JSON.stringify({ controller: "0", sequence: 1 }));
  assert.equal(savedAttacker("7"), null);
  assert.equal(savedAttacker("8"), null);
  saveAttacker("5", null);
  assert.equal(savedAttacker("5"), null);
});
