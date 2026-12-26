import { afterEach, test } from "node:test";
import assert from "node:assert/strict";
import { replaceQuery } from "./query.ts";

function openAt(address: string) {
  const shown = { url: new URL(address, "https://jogo.test") };
  Object.assign(globalThis, {
    location: { href: shown.url.href },
    history: {
      state: null,
      replaceState: (_state: unknown, _title: string, url: URL) => (shown.url = url),
    },
  });
  return () => shown.url.pathname + shown.url.search + shown.url.hash;
}

afterEach(() => {
  Reflect.deleteProperty(globalThis, "location");
  Reflect.deleteProperty(globalThis, "history");
});

test("o filtro da tela aberta vai para o endereço, e o vazio sai dele", () => {
  const address = openAt("/colecao?epoca=dm&busca=mago#topo");
  replaceQuery("/colecao", { epoca: "", pacote: "12" });
  assert.equal(address(), "/colecao?busca=mago&pacote=12#topo");
});

test("a barra no fim do endereço não atrapalha", () => {
  const address = openAt("/loja/");
  replaceQuery("/loja", { epoca: "gx" });
  assert.equal(address(), "/loja/?epoca=gx");
});

test("a tela que a pessoa já deixou não escreve no endereço da outra", () => {
  const address = openAt("/colecao/pacotes?epoca=dm#pacote-12");
  replaceQuery("/colecao", { epoca: "", pacote: "12", ver: "todas" });
  assert.equal(address(), "/colecao/pacotes?epoca=dm#pacote-12");
});
