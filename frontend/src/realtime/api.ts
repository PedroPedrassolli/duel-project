import type { TokenRequest } from "@ably/pubsub-device";
import { ApiError, NetworkError, request } from "../api.ts";

export const realtimeToken = async () =>
  (await request<{ data: TokenRequest }>("POST", "/api/realtime/token")).data;

export const tokenWorthRetrying = (error: unknown) =>
  error instanceof NetworkError ||
  (error instanceof ApiError && error.status >= 500 && error.status !== 503);
