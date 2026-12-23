import { expect, test } from "@playwright/test";
import { mockSession, PLAYER } from "./support.ts";
import { mockApi, ROOM } from "./layoutMocks.ts";

const CONNECTED = 4;
const ATTACH = 10;
const ATTACHED = 11;
const MESSAGE = 15;
const CAN_SUBSCRIBE = 1 << 18;
const CHANNEL = `private:user:${PLAYER.id}`;

test("a sala fica ao vivo: o navegador se apresenta como aparelho do jogador e recebe a mudança na hora (GXP-355)", async ({
  page,
}) => {
  await mockSession(page, { loggedIn: true });
  await mockApi(page);
  const now = Date.now();
  const token = { keyName: "app.chave", clientId: String(PLAYER.id), capability: "{}" };
  await page.route("**/api/realtime/token", (route) =>
    route.fulfill({
      json: {
        data: { ...token, ttl: 3_600_000, timestamp: now, nonce: "0".repeat(16), mac: "mac" },
      },
    }),
  );
  const agents: string[] = [];
  await page.route("https://main.realtime.ably.net/keys/**", (route) => {
    agents.push(route.request().headers()["ably-agent"] ?? "");
    return route.fulfill({
      headers: { "access-control-allow-origin": "*", "access-control-allow-headers": "*" },
      json: { ...token, token: "app.token", issued: now, expires: now + 3_600_000 },
    });
  });
  let announce: (room: unknown) => void = () => {};
  await page.routeWebSocket(/^wss:\/\/main\.realtime\.ably\.net/, (socket) => {
    const send = (message: object) => socket.send(JSON.stringify(message));
    socket.onMessage((text) => {
      const { action, channel } = JSON.parse(String(text));
      if (action === ATTACH) {
        send({ action: ATTACHED, channel, channelSerial: "1", flags: CAN_SUBSCRIBE });
      }
    });
    announce = (room) =>
      send({
        action: MESSAGE,
        channel: CHANNEL,
        channelSerial: "2",
        id: "aviso:0",
        timestamp: now,
        messages: [{ name: "room.updated", data: JSON.stringify(room), encoding: "json" }],
      });
    send({
      action: CONNECTED,
      connectionId: "conexao",
      connectionDetails: {
        connectionKey: "conexao!chave",
        clientId: token.clientId,
        connectionStateTtl: 120_000,
        maxIdleInterval: 15_000,
        maxMessageSize: 65_536,
      },
    });
  });

  await page.goto("/salas/ABC234");
  await expect(page.getByRole("status").filter({ hasText: "Ao vivo." })).toBeVisible();
  expect(agents.join(" ")).toContain("ably-pubsub-device");
  await expect(page.getByText("Vaga livre")).toBeVisible();

  const syrus = { seat: 1, user_id: 2, nickname: "Syrus", ready: false, deck_chosen: false };
  await expect(async () => {
    announce({ ...ROOM, players: [...ROOM.players, syrus] });
    await expect(page.getByText("Syrus")).toBeVisible({ timeout: 500 });
  }).toPass({ timeout: 10_000 });
  await expect(page.getByText("Vaga livre")).toHaveCount(0);
});
