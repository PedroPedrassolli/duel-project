import { test } from "node:test";
import assert from "node:assert/strict";
import type { MetricWithAttribution } from "web-vitals/attribution";
import { detailsOf, routePattern } from "./vitals.ts";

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

test("o LCP e o CLS levam o elemento, cortado em 120 letras, e a espera para desenhar", () => {
  const lcp = metric({
    name: "LCP",
    attribution: { target: "main > img.hero-card", elementRenderDelay: 2100.6 },
  });
  assert.deepEqual(detailsOf(lcp), { lcp_render: 2101, lcp_target: "main > img.hero-card" });
  const cls = metric({ name: "CLS", attribution: { largestShiftTarget: "a".repeat(200) } });
  assert.deepEqual(detailsOf(cls), { cls_target: "a".repeat(120) });
  assert.deepEqual(detailsOf(metric({ name: "CLS", attribution: {} })), {});
  assert.deepEqual(detailsOf(metric({ name: "INP", attribution: {} })), {});
});
