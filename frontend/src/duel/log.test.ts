import { test } from "node:test";
import assert from "node:assert/strict";
import { chainReason, describe } from "./log.ts";

const cards = new Map([
  [46986414, { id: 1, code: 46986414, name: "Dark Magician", name_pt: "Mago Negro" }],
  [89631139, { id: 2, code: 89631139, name: "Blue-Eyes White Dragon" }],
]);
const ctx = { you: 0, names: ["JadenYuki", "Syrus"], cards, language: "pt" as const };
const line = (event: Record<string, unknown>) => describe({ id: 1, type: "", ...event }, ctx);
const at = (controller: number, location: number, sequence = 0, position = 0x1) => ({
  controller,
  location,
  sequence,
  position,
});

test("carta revelada, carta do Deck vista só pelo outro e valor declarado (GXP-236)", () => {
  const reveal = (team: number, codes: number[]) =>
    line({ type: "reveal", team, cards: codes.map((code) => ({ code, ...at(0, 1) })) });
  assert.equal(reveal(0, [46986414]), "Revelada: Mago Negro.");
  assert.equal(reveal(1, [0, 46986414]), "Reveladas: uma carta e Mago Negro.");
  assert.equal(reveal(1, [0]), "Syrus olhou uma carta do Deck.");
  assert.equal(reveal(1, [0, 0]), "Syrus olhou 2 cartas do Deck.");
  assert.equal(
    line({ type: "hint", code: 46986414, ...at(0, 4), kind: "number", value: 3000 }),
    "Valor declarado em Mago Negro: 3000.",
  );
  assert.equal(
    line({ type: "hint", code: 0, ...at(1, 8), kind: "turn", value: 2 }),
    "Contagem de turnos: 2.",
  );
});

test("o resultado da moeda na carta entra no registro só quando aparece (GXP-258)", () => {
  assert.equal(
    line({ type: "hint", code: 46986414, ...at(0, 4), kind: "coin", value: 62 }),
    "Resultado da moeda em Mago Negro: Cara.",
  );
  assert.equal(line({ type: "hint", code: 46986414, ...at(0, 4), kind: "coin", value: 0 }), null);
});

test("o turno, a Batalha e a compra viram uma linha para cada lado", () => {
  assert.equal(line({ type: "turn", team: 1 }), "Novo turno: vez de Syrus.");
  assert.equal(line({ type: "phase", phase: 0x08 }), "Fase de Batalha.");
  assert.equal(line({ type: "phase", phase: 0x04 }), null);
  assert.equal(line({ type: "draw", team: 0, codes: [46986414] }), "Você comprou Mago Negro.");
  assert.equal(line({ type: "draw", team: 1, count: 2 }), "Syrus comprou 2 cartas.");
});

test("o combate sem destruição diz qual efeito protegeu, ou só que nada caiu (report 21)", () => {
  assert.equal(line({ type: "battle", codes: [] }), "Nada foi destruído em batalha.");
  assert.equal(
    line({ type: "battle", codes: [46986414, 89631139] }),
    "O efeito de Mago Negro e Blue-Eyes White Dragon impediu a destruição em batalha.",
  );
});

test("invocação, carta baixada e carta que muda de lugar", () => {
  const summon = { type: "summon", code: 89631139, ...at(1, 4, 2) };
  assert.equal(line({ ...summon, kind: "normal" }), "Syrus invocou Blue-Eyes White Dragon.");
  assert.equal(
    line({ ...summon, kind: "special" }),
    "Syrus invocou Blue-Eyes White Dragon por Invocação-Especial.",
  );
  assert.equal(line({ type: "set", code: 0, ...at(1, 8) }), "Syrus baixou uma magia ou armadilha.");
  const move = (code: number, from: object, to: object, reason = 0) =>
    line({ type: "move", code, from, to, reason });
  assert.equal(
    move(46986414, at(0, 4), at(0, 16), 0x21),
    "A carta Mago Negro foi destruída em batalha.",
  );
  assert.equal(move(0, at(1, 2), at(1, 16), 0x4000), "Uma carta foi descartada.");
  assert.equal(move(0, at(1, 1), at(1, 2)), "Syrus adicionou uma carta do Deck à mão.");
  assert.equal(move(46986414, at(0, 2, 0, 10), at(0, 4)), null, "a invocação já conta");
});

test("monstro que muda de zona e monstros que trocam de lugar (GXP-469)", () => {
  const moved = (code: number, controller: number, sequence: number) =>
    line({
      type: "move",
      code,
      from: at(controller, 4),
      to: at(controller, 4, sequence),
      reason: 0,
    });
  assert.equal(
    moved(46986414, 0, 5),
    "A carta Mago Negro mudou de zona: Zona de Monstros Adicional da esquerda.",
  );
  assert.equal(
    moved(0, 1, 3),
    "Uma carta mudou de zona: zona de monstro do oponente, 2ª da esquerda.",
  );
  const swap = { type: "swap", cards: [{ code: 46986414 }, { code: 89631139 }] };
  assert.equal(line(swap), "Mago Negro e Blue-Eyes White Dragon trocaram de lugar.");
});

test("carta que muda de lado ou de posição", () => {
  const taken = (code: number) =>
    line({ type: "move", code, from: at(1, 4), to: at(0, 4), reason: 0 });
  assert.equal(taken(46986414), "Você assumiu o controle de Mago Negro.");
  assert.equal(taken(0), "Você assumiu o controle de uma carta.");

  const turned = (from: number, to: number) => line({ type: "position", code: 46986414, from, to });
  assert.equal(turned(0x8, 0x1), "A carta Mago Negro foi virada para cima.");
  assert.equal(turned(0x1, 0x8), "A carta Mago Negro foi virada para baixo.");
  assert.equal(turned(0x1, 0x4), "A carta Mago Negro mudou para Posição de Defesa.");
  assert.equal(turned(0x4, 0x1), "A carta Mago Negro mudou para Posição de Ataque.");

  const flip = { type: "summon", kind: "flip", ...at(1, 4) };
  assert.equal(
    line({ ...flip, code: 89631139 }),
    "Syrus virou Blue-Eyes White Dragon para cima (Invocação-Virar).",
  );
  assert.equal(line({ ...flip, code: 0 }), "Syrus virou uma carta para cima (Invocação-Virar).");
});

test("pedra, papel e tesoura diz o que cada lado jogou", () => {
  assert.equal(
    line({ type: "hands", hands: [2, 1] }),
    "Pedra, papel e tesoura: você, pedra; Syrus, tesoura.",
  );
  assert.equal(
    describe({ id: 1, type: "hands", hands: [3, 2] }, { ...ctx, you: 1 }),
    "Pedra, papel e tesoura: JadenYuki, papel; você, pedra.",
  );
});

test("corrente, ataque, PV e o fim", () => {
  assert.equal(
    line({ type: "chain", code: 46986414, ...at(0, 4), link: 1 }),
    "Elo 1: você ativou Mago Negro.",
  );
  assert.equal(line({ type: "chain_negated", link: 1 }), "O elo 1 foi negado.");
  assert.equal(line({ type: "chain_solved", link: 1 }), null);
  const attacker = { ...at(0, 4, 2), code: 46986414 };
  assert.equal(
    line({ type: "attack", attacker, target: at(1, 4, 0, 0x8) }),
    "Mago Negro atacou um monstro com a face para baixo.",
  );
  assert.equal(line({ type: "attack", attacker, target: null }), "Mago Negro atacou diretamente.");
  assert.equal(
    line({ type: "lp", kind: "damage", team: 1, amount: 2500 }),
    "Syrus perdeu 2.500 PV.",
  );
  assert.equal(line({ type: "lp", kind: "cost", team: 0, amount: 800 }), "Você pagou 800 PV.");
  assert.equal(
    line({ type: "lp", kind: "set", team: 1, amount: 4000 }),
    "Syrus ficou com 4.000 PV.",
  );
  assert.equal(line({ type: "win", player: 1, reason: 0 }), "Syrus venceu.");
  assert.equal(line({ type: "win", player: 2, reason: 0 }), "Empate.");
});

test("o alvo e as cartas que o efeito escolheu viram linha, com o nome só do que este lado vê", () => {
  const card = (code: number, place = at(1, 4, 2)) => ({ ...place, code });
  assert.equal(line({ type: "target", cards: [card(89631139)] }), "Alvo: Blue-Eyes White Dragon.");
  assert.equal(
    line({ type: "target", cards: [card(89631139), card(0, at(1, 8, 0, 0xa))] }),
    "Alvos: Blue-Eyes White Dragon e uma carta.",
  );
  assert.equal(line({ type: "selected", cards: [card(46986414)] }), "Escolhida: Mago Negro.");
});

test("a janela de corrente diz o que a abriu: o elo, o que aconteceu ou o momento", () => {
  const summon = { id: 7, type: "summon", kind: "normal", code: 89631139, ...at(1, 4, 2) };
  const link = { code: 46986414, link: 2, ...at(0, 8, 1) };

  assert.equal(chainReason(0, [summon], [link], ctx), "Elo 2: você ativou Mago Negro.");
  assert.equal(
    chainReason(0, [summon], [{ code: 89631139, link: 1, ...at(1, 4) }, link], ctx),
    "Elo 2: você ativou Mago Negro.",
    "com mais de um elo, vale o último",
  );
  assert.equal(chainReason(0x40, [summon], [], ctx), "Syrus invocou Blue-Eyes White Dragon.");
  assert.equal(
    chainReason(0x8, [summon, { id: 8, type: "phase", phase: 0x08 }], [], ctx),
    "Começo da Fase de Batalha.",
  );
  assert.equal(chainReason(0, [], [], ctx), null);
});

test("matéria de Xyz e carta Pêndulo que vai para o Extra", () => {
  const move = (to: object) =>
    line({ type: "move", code: 46986414, from: at(0, 4), to, reason: 0 });
  assert.equal(move(at(0, 0x84, 1, 0)), "A carta Mago Negro virou matéria de um monstro Xyz.");
  assert.equal(move(at(0, 0x40)), "A carta Mago Negro foi para o Extra com a face para cima.");
  assert.equal(move(at(0, 0x40, 0, 0x8)), "A carta Mago Negro voltou para o Extra.");
});
