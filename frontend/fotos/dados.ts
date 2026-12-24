import { readFileSync } from "node:fs";
import type { Page } from "@playwright/test";
import type { CardSummary, Pack } from "../src/catalog/api.ts";
import { PLAYER, mockSession } from "../e2e/support.ts";
import { mockApi } from "../e2e/layoutMocks.ts";
import { ERA_DATA } from "../e2e/eraMocks.ts";

const read = <T>(name: string) =>
  (JSON.parse(readFileSync(`fotos/${name}.json`, "utf8")) as { data: T }).data;
export const cards = read<CardSummary[]>("cartas");
export const packs = read<Pack[]>("pacotes");
const ERAS = ["gx", "5ds", "zexal", "arcv"];

const chance: Record<string, (pack: number) => number> = {
  vazia: () => 0,
  pequena: (pack) => [0.55, 0.4, 0.3, 0.1][pack] ?? 0,
  grande: (pack) => [1, 0.97, 0.9, 1, 0.75, 0.6, 0.45, 0.3, 0.12, 0][pack % 10] ?? 0,
};

function collection(size: string) {
  const owned = new Set<number>();
  packs.forEach((pack, index) => {
    const wanted = Math.round((pack.card_ids?.length ?? 0) * (chance[size]?.(index) ?? 0));
    for (const id of (pack.card_ids ?? []).slice(0, wanted)) owned.add(id);
  });
  const progress = (list: number[]) => {
    const mine = list.filter((id) => owned.has(id)).length;
    return {
      owned: mine,
      cards: list.length,
      percent: list.length ? Math.round((mine * 1000) / list.length) / 10 : 0,
    };
  };
  return {
    data: [...owned].map((card_id) => ({
      card_id,
      quantity: 1 + (card_id % 3),
      obtained_at: "2026-12-22T12:00:00Z",
      new: false,
    })),
    meta: {
      total: progress(cards.map((card) => card.id)),
      packs: packs.map((pack) => ({ id: pack.id, ...progress(pack.card_ids ?? []) })),
      eras: ERAS.map((id) => ({
        id,
        ...progress(cards.filter((card) => card.era === id).map((card) => card.id)),
      })),
    },
  };
}

export async function prepare(page: Page, size: string) {
  await mockSession(page, { loggedIn: true, new_eras: true });
  await page.route("**/api/session", (route) =>
    route.fulfill({
      json: {
        user: { ...PLAYER, email_verified: true },
        csrf_token: "x",
        duel: null,
        room: null,
        maintenance: {},
        new_eras: true,
      },
    }),
  );
  await mockApi(page, 0, {
    ...ERA_DATA,
    "/api/cards": cards,
    "/api/packs": packs,
    "/api/collection": collection(size),
  });
  await page.route(/\/api\/cards\?pack=\d+$/, (route) => {
    const id = Number(new URL(route.request().url()).searchParams.get("pack"));
    const wanted = new Set(packs.find((pack) => pack.id === id)?.card_ids);
    return route.fulfill({
      json: {
        data: cards.filter((card) => wanted.has(card.id)).map((card) => ({ ...card, rarity: "common" })),
      },
    });
  });
}
