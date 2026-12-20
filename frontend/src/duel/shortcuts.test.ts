import { test } from "node:test";
import assert from "node:assert/strict";
import { shortcutFor } from "./shortcuts.ts";

const press = { key: " ", target: "BODY", modalOpen: false, repeat: false, withModifier: false };

test("Espaço faz a ação principal e Esc fecha", () => {
  assert.equal(shortcutFor(press), "main");
  assert.equal(shortcutFor({ ...press, key: "Escape" }), "close");
  assert.equal(shortcutFor({ ...press, key: "Enter" }), null);
});

test("com o foco num botão, link ou campo, o Espaço fica com ele", () => {
  for (const target of ["BUTTON", "A", "INPUT", "SELECT", "TEXTAREA", "SUMMARY"]) {
    assert.equal(shortcutFor({ ...press, target }), null, target);
  }
  assert.equal(shortcutFor({ ...press, target: "MAIN" }), "main");
});

test("o Esc fecha a carta mesmo com o foco nela, mas não dentro de um campo", () => {
  const escape = { ...press, key: "Escape" };
  assert.equal(shortcutFor({ ...escape, target: "BUTTON" }), "close");
  for (const target of ["INPUT", "SELECT", "TEXTAREA"]) {
    assert.equal(shortcutFor({ ...escape, target }), null, target);
  }
});

test("com uma janela aberta, segurando a tecla ou com Ctrl, Alt e ⌘, nada acontece", () => {
  assert.equal(shortcutFor({ ...press, modalOpen: true }), null);
  assert.equal(shortcutFor({ ...press, key: "Escape", modalOpen: true }), null);
  assert.equal(shortcutFor({ ...press, repeat: true }), null);
  assert.equal(shortcutFor({ ...press, withModifier: true }), null);
});
