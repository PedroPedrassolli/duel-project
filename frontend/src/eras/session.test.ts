import { test } from "node:test";
import assert from "node:assert/strict";
import { setTimeout } from "node:timers/promises";
import { QueryClient } from "@tanstack/react-query";
import { catalogQuery } from "../catalog/api.ts";
import { queryKeys } from "../queryKeys.ts";
import { sessionWithEras } from "./session.ts";

const FIVE = ["dm", "gx", "5ds", "zexal", "arcv"];
const SESSION = { queryKey: queryKeys.session, queryFn: sessionWithEras };

function serverWith(eras: string[]) {
  const asked: [string, RequestCache | undefined][] = [];
  globalThis.fetch = (path, options) => {
    asked.push([String(path), options?.cache]);
    const body = path === "/api/session" ? { user: null, csrf_token: "x", eras } : { data: [] };
    return Promise.resolve(new Response(JSON.stringify(body)));
  };
  return asked;
}

async function openSite() {
  const client = new QueryClient();
  serverWith(FIVE);
  await client.fetchQuery(SESSION);
  client.setQueryData(queryKeys.characters, []);
  return client;
}

test("quando uma época abre, as cartas vêm do servidor, e não da cópia do navegador", async () => {
  const client = await openSite();
  const asked = serverWith([...FIVE, "vrains"]);
  await client.fetchQuery(SESSION);
  await client.fetchQuery(catalogQuery);
  await setTimeout(0);
  assert.deepEqual(asked, [
    ["/api/session", undefined],
    ["/api/cards", "reload"],
    ["/api/packs", "reload"],
  ]);
  assert.equal(client.getQueryState(queryKeys.characters)?.isInvalidated, true);
  assert.equal(client.getQueryState(queryKeys.session)?.isInvalidated, false);
});

test("com as mesmas épocas, nada é buscado de novo além da sessão", async () => {
  const client = await openSite();
  const asked = serverWith(FIVE);
  await client.fetchQuery(SESSION);
  await setTimeout(0);
  assert.deepEqual(asked, [["/api/session", undefined]]);
  assert.equal(client.getQueryState(queryKeys.characters)?.isInvalidated, false);
});
