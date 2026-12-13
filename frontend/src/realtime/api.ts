import type { TokenRequest } from "ably";
import { request } from "../api.ts";

export const realtimeToken = async () =>
  (await request<{ data: TokenRequest }>("POST", "/api/realtime/token")).data;
