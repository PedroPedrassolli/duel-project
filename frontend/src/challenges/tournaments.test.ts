import { test } from "node:test";
import assert from "node:assert/strict";
import type { EraId } from "../eras/eras.ts";
import { doneByEra, eraInProgress, isTournament, type Tournament } from "./tournaments.ts";

const tournament = (era: EraId, progress: number, target: number): Tournament => ({
  id: `${era}_${target}`,
  name: "Campeonato",
  goal: "Vencer",
  reward: "Abre um pacote na loja",
  progress,
  target,
  done: progress >= target,
  repeats: false,
  era,
});

test("campeonato é a missão que tem época", () => {
  const { era, ...mission } = tournament("dm", 0, 5);
  assert.equal(era, "dm");
  assert.equal(isTournament(mission), false);
  assert.equal(isTournament(tournament("dm", 0, 5)), true);
});

test("cada época mostra quantos campeonatos já foram vencidos", () => {
  const all = [tournament("dm", 5, 5), tournament("dm", 7, 10), tournament("arcv", 0, 5)];
  assert.deepEqual(doneByEra(all), { dm: "1 de 2", arcv: "0 de 1" });
});

test("a aba aberta é a do campeonato por vencer com mais vitórias; sem nenhum, a primeira época", () => {
  const dm = [tournament("dm", 5, 5), tournament("dm", 7, 10)];
  assert.equal(eraInProgress([...dm, tournament("zexal", 8, 10)]), "zexal");
  assert.equal(eraInProgress([...dm, tournament("zexal", 5, 5)]), "dm");
  assert.equal(eraInProgress([tournament("gx", 0, 5), tournament("zexal", 0, 5)]), "gx");
  assert.equal(eraInProgress([tournament("zexal", 5, 5)]), "dm");
});
