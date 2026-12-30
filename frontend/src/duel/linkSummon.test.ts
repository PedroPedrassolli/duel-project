import assert from "node:assert/strict";
import { test } from "node:test";
import type { CardSummary } from "../catalog/api.ts";
import type { Prompt } from "./api.ts";
import { bestSum, linkMaterials } from "./linkSummon.ts";
import { materialsTask, zoneTask } from "./tableTask.ts";

const TALKER = 53413628;
const BALANCER = 8567955;
const TRANSCODE: CardSummary = { id: 1, code: 46947713, name: "Transcode Talker", link: 3 };
const CARDS = new Map<number, CardSummary>([
  [TALKER, { id: 2, code: TALKER, name: "Code Talker", link: 2 }],
  [BALANCER, { id: 3, code: BALANCER, name: "Balancer Lord" }],
]);

const at = (code: number, sequence: number, location = 4) => ({
  code,
  controller: 0,
  location,
  sequence,
});
const prompt = (more: Record<string, unknown> = {}): Prompt => ({
  type: "select_unselect_card",
  player: 0,
  hint: 533,
  selectable: [at(BALANCER, 2)],
  unselectable: [],
  cancelable: true,
  finishable: false,
  ...more,
});
const nameOf = (code: number) => CARDS.get(code)?.name ?? "";

test("um Link-2 conta como 1 ou 2, e a soma mostrada nunca passa do que falta", () => {
  assert.equal(bestSum([], 3), 0);
  assert.equal(bestSum([2], 3), 2);
  assert.equal(bestSum([2, 1], 3), 3);
  assert.equal(bestSum([2, 2], 3), 3);
  assert.equal(bestSum([3, 1], 2), 2);
});

test("as matérias na mesa guardam o lugar e o índice da resposta, com a soma", () => {
  const found = linkMaterials(
    prompt({ unselectable: [at(TALKER, 5)], cancelable: false }),
    CARDS,
    TRANSCODE,
  );
  assert.deepEqual(
    [...(found?.places ?? [])],
    [
      ["0-4-2", 0],
      ["0-4-5", 1],
    ],
  );
  assert.deepEqual(found?.chosen, ["0-4-5"]);
  assert.equal(found?.heading, "Soma 2 de 3");
});

test("matéria do Cemitério, ou outra pergunta parecida, continua na janela", () => {
  assert.equal(linkMaterials(prompt({ selectable: [at(BALANCER, 0, 16)] }), CARDS), undefined);
  assert.equal(linkMaterials(prompt({ hint: 512 }), CARDS), undefined);
  assert.equal(linkMaterials(undefined, CARDS), undefined);
});

test("Voltar tira a última matéria tocada e, sem nenhuma, cancela a invocação", () => {
  const sent: number[] = [];
  const task = (more: Record<string, unknown>, picked: string[] = []) => {
    const materials = linkMaterials(prompt(more), CARDS, TRANSCODE);
    assert.ok(materials);
    return materialsTask({
      materials,
      name: "Transcode Talker",
      picked,
      nameOf,
      onIndex: (index) => sent.push(index),
    });
  };
  const empty = task({});
  assert.equal(empty.back?.label, "Cancelar a invocação");
  assert.equal(empty.main.disabled, true);
  empty.back?.run();

  const two = { selectable: [], unselectable: [at(BALANCER, 2), at(TALKER, 5)], finishable: true };
  const full = task(two, ["0-4-5", "0-4-2"]);
  assert.equal(full.heading, "Soma 3 de 3");
  assert.equal(full.line, "Toque em Invocar para trazer Transcode Talker.");
  assert.equal(full.back?.label, "Tirar Balancer Lord");
  full.back?.run();
  full.main.run();
  assert.deepEqual(sent, [-1, 0, -1]);
  assert.equal(task(two).back?.label, "Tirar Code Talker");
});

test("sem saber quem vai ser invocado, a barra não inventa a soma", () => {
  const materials = linkMaterials(prompt(), CARDS);
  assert.equal(materials?.heading, "Matérias de Link");
});

test("a escolha da zona diz qual carta vai para lá", () => {
  assert.equal(
    zoneTask("Decode Talker", () => {}).line,
    "Toque em outra zona para mudar o lugar de Decode Talker.",
  );
});
