import { test } from "node:test";
import assert from "node:assert/strict";
import { ApiError, NetworkError } from "../api.ts";
import { tokenWorthRetrying } from "./api.ts";

test("tenta de novo quando o servidor está fora do ar", () => {
  assert.equal(tokenWorthRetrying(new NetworkError(new TypeError("failed"))), true);
  assert.equal(tokenWorthRetrying(new ApiError(500, "erro")), true);
  assert.equal(tokenWorthRetrying(new ApiError(502, "erro")), true);
});

test("não tenta de novo quando o tempo real está desligado ou o acesso foi negado", () => {
  assert.equal(tokenWorthRetrying(new ApiError(503, "desligado")), false);
  assert.equal(tokenWorthRetrying(new ApiError(401, "sem login")), false);
  assert.equal(tokenWorthRetrying(new Error("outro")), false);
});
