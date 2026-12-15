import { test } from "node:test";
import assert from "node:assert/strict";
import type { MetricWithAttribution } from "web-vitals/attribution";
import {
  addInteraction,
  addShift,
  detailsOf,
  newShifts,
  routePattern,
  selectorOf,
} from "./vitals.ts";

const layout = { route: { path: "/" } };

test("a tela vai sem ids: o caminho da rota, não o endereço visitado", () => {
  assert.equal(routePattern([layout, { route: { path: "duelo/:id" } }]), "/duelo/:id");
  assert.equal(routePattern([layout, { route: {} }]), "/");
  assert.equal(routePattern([layout, { route: { path: "*" } }]), "/*");
});

const metric = (fields: object) => fields as unknown as MetricWithAttribution;

test("o TTFB leva como a página abriu e as partes do tempo, arredondadas", () => {
  const ttfb = metric({
    name: "TTFB",
    navigationType: "reload",
    attribution: {
      waitingDuration: 10.4,
      cacheDuration: 2,
      dnsDuration: 9000.6,
      connectionDuration: 1500,
      requestDuration: 80.2,
    },
  });
  assert.deepEqual(detailsOf(ttfb), {
    navigation: "reload",
    ttfb_wait: 12,
    ttfb_dns: 9001,
    ttfb_connection: 1500,
    ttfb_request: 80,
  });
  const soft = metric({ ...ttfb, navigationType: "soft-navigation" });
  assert.equal(detailsOf(soft).navigation, undefined);
});

test("o LCP leva o elemento, cortado em 120 letras, e as partes do tempo", () => {
  const lcp = metric({
    name: "LCP",
    attribution: {
      target: "main > img.hero-card",
      resourceLoadDelay: 3900.4,
      resourceLoadDuration: 1200.5,
      elementRenderDelay: 2100.6,
    },
  });
  assert.deepEqual(detailsOf(lcp), {
    lcp_load_delay: 3900,
    lcp_load_time: 1201,
    lcp_render: 2101,
    lcp_target: "main > img.hero-card",
  });
  const long = metric({ ...lcp, attribution: { ...lcp.attribution, target: "a".repeat(200) } });
  assert.equal(detailsOf(long).lcp_target, "a".repeat(120));
  assert.deepEqual(detailsOf(metric({ name: "FCP", attribution: {} })), {});
});

type Node = Parameters<typeof selectorOf>[0];

const element = (nodeName: string, fields: object = {}, parentNode: Node = null): Node => ({
  nodeType: 1,
  nodeName,
  parentNode,
  ...fields,
});

test("o elemento vira um seletor com a tag e as classes, até o id ou o body", () => {
  const body = element("BODY");
  const main = element("MAIN", { id: "conteudo" }, body);
  const img = element("IMG", { classList: ["hero-card"] }, element("SECTION", {}, main));
  assert.equal(selectorOf(img), "#conteudo>section>img.hero-card");
  assert.equal(selectorOf(element("DIV", {}, body)), "body>div");
  assert.equal(selectorOf(element("DIV", {}, { nodeType: 9, nodeName: "#document" })), "div");
  assert.equal(selectorOf({ nodeType: 3, nodeName: "#text" }), undefined);
  assert.equal(selectorOf(null), undefined);
  const wide = element(
    "P",
    { classList: ["x".repeat(70)] },
    element("DIV", { classList: ["y".repeat(70)] }),
  );
  assert.equal(selectorOf(wide), `p.${"x".repeat(70)}`);
  assert.equal(
    selectorOf(element("P", { classList: ["z".repeat(200)] })),
    `p.${"z".repeat(200)}`.slice(0, 120),
  );
});

const visit = () => ({
  route: "/",
  metrics: {} as Record<string, number>,
  details: {} as Record<string, string | number>,
});

test("o CLS da tela é a pior janela de pulos e leva o elemento do maior pulo", () => {
  const screen = visit();
  const shifts = newShifts();
  const shift = (startTime: number, value: number, target?: string, hadRecentInput = false) =>
    addShift(screen, shifts, { startTime, value, target, hadRecentInput });

  shift(100, 0.05, "img.hero-card");
  shift(600, 0.04);
  assert.ok(Math.abs((screen.metrics.CLS ?? 0) - 0.09) < 1e-9);
  assert.equal(screen.details.cls_target, "img.hero-card");

  shift(3000, 0.06, "div.seats");
  assert.ok(Math.abs((screen.metrics.CLS ?? 0) - 0.09) < 1e-9);
  assert.equal(screen.details.cls_target, "img.hero-card");

  shift(3200, 0.5, "x", true);
  for (let time = 3500; time <= 9000; time += 500) shift(time, 0.01);
  assert.ok(Math.abs((screen.metrics.CLS ?? 0) - 0.16) < 1e-9);
  assert.equal(screen.details.cls_target, "div.seats");

  shift(12000, 0.3);
  assert.equal(screen.metrics.CLS, 0.3);
  assert.equal(screen.details.cls_target, undefined);
});

test("o INP da tela é a interação mais lenta que aconteceu nela", () => {
  const screen = visit();
  addInteraction(screen, 48);
  addInteraction(screen, 312);
  addInteraction(screen, 96);
  assert.equal(screen.metrics.INP, 312);
});
