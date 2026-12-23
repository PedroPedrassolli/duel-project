import { useEffect, useRef, useState } from "react";
import {
  createClient,
  FetchRequest,
  WebSocketTransport,
  type PubSubClient,
} from "@ably/pubsub-device/modular";
import type { TokenRequest } from "@ably/pubsub-device";
import { noteRealtime, noteRealtimeIssue } from "../report/journal.ts";
import { realtimeToken, tokenWorthRetrying } from "./api.ts";

export type RealtimeMode = "connecting" | "live" | "polling";

const HIDDEN_CLOSE_MS = 2 * 60 * 1000;
const TOKEN_RETRY_MS = 30 * 1000;

export function useRealtime(
  userId: number | undefined,
  onEvent: (name: string, data: unknown) => void,
): RealtimeMode {
  const [mode, setMode] = useState<RealtimeMode>("connecting");
  useEffect(() => noteRealtime(mode === "connecting" ? undefined : mode === "live"), [mode]);
  useEffect(() => () => noteRealtime(undefined), []);
  const handler = useRef(onEvent);
  useEffect(() => {
    handler.current = onEvent;
  });

  useEffect(() => {
    if (userId === undefined) return;
    let client: PubSubClient | undefined;
    let hiddenTimer: number | undefined;
    let retryTimer: number | undefined;
    let stopped = false;

    function goPolling() {
      if (!stopped) setMode("polling");
    }

    function start() {
      realtimeToken().then(connect, (error: unknown) => {
        noteRealtimeIssue(`token: ${String(error)}`);
        goPolling();
        if (!stopped && tokenWorthRetrying(error)) {
          retryTimer = window.setTimeout(start, TOKEN_RETRY_MS);
        }
      });
    }

    function connect(first: TokenRequest) {
      if (stopped) return;
      let pending: TokenRequest | undefined = first;
      client = createClient({
        clientId: String(userId),
        authCallback: (_params, callback) => {
          const next = pending ? Promise.resolve(pending) : realtimeToken();
          pending = undefined;
          next.then(
            (value) => callback(null, value),
            (error: unknown) => callback(String(error), null),
          );
        },
        plugins: { WebSocketTransport, FetchRequest },
      });
      client.connection.on((change) => {
        if (change.current === "connected") setMode("live");
        else if (change.current !== "connecting") {
          noteRealtimeIssue(
            `${change.current}: ${change.reason ? String(change.reason) : "sem motivo"}`,
          );
          setMode("polling");
        }
      });
      client.channels
        .get(`private:user:${userId}`)
        .subscribe((message) => handler.current(message.name ?? "", message.data))
        .catch((error: unknown) => {
          noteRealtimeIssue(`canal: ${String(error)}`);
          goPolling();
        });
    }

    start();

    function onVisibility() {
      if (document.hidden) {
        hiddenTimer = window.setTimeout(() => client?.connection.close(), HIDDEN_CLOSE_MS);
      } else {
        window.clearTimeout(hiddenTimer);
        if (client?.connection.state === "closed") client.connection.connect();
      }
    }
    document.addEventListener("visibilitychange", onVisibility);

    return () => {
      stopped = true;
      window.clearTimeout(hiddenTimer);
      window.clearTimeout(retryTimer);
      document.removeEventListener("visibilitychange", onVisibility);
      client?.close();
    };
  }, [userId]);

  return mode;
}
