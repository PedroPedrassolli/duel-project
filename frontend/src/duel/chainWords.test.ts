import { test } from "node:test";
import assert from "node:assert/strict";
import { chainWords } from "./chainWords.ts";

test("com uma corrente aberta, a pergunta é encadear", () => {
  assert.deepEqual(chainWords(false, true), {
    title: "Encadear?",
    verb: "Encadear",
    skip: "Não encadear",
  });
});

test("sem corrente aberta, a pergunta é ativar um efeito", () => {
  assert.deepEqual(chainWords(false, false), {
    title: "Ativar um efeito agora?",
    verb: "Ativar",
    skip: "Não ativar",
  });
});

test("efeito obrigatório só escolhe a ordem, sem pular", () => {
  assert.deepEqual(chainWords(true, false), {
    title: "Qual efeito obrigatório resolve primeiro?",
    verb: "Resolver",
    skip: null,
  });
  assert.equal(chainWords(true, true).skip, null);
});
