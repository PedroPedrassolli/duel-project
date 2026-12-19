import assert from "node:assert/strict";
import { test } from "node:test";
import { combatPreview } from "./combat.ts";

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

test("virado para baixo não revela a DEF, e sem atacante ou alvo não há prévia", () => {
  assert.equal(
    combatPreview(card({ atk: 1000 }), { face_down: true, defense: true }),
    "Está virado para baixo: o resultado depende da DEF dele.",
  );
  assert.equal(
    combatPreview(card({ atk: 0 }), card({ atk: 0 })),
    "Seu 0 empata com o ATK 0: os dois são destruídos.",
  );
  assert.equal(combatPreview(undefined, card({ atk: 1 })), null);
  assert.equal(combatPreview(card({ atk: 1 }), null), null);
});
