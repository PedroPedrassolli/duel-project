import type { CardSummary, Pack } from "../catalog/api.ts";
import { displayName, hasName, plain, type Language } from "../catalog/cards.ts";
import type { ShopPack } from "./api.ts";

export const PACK_STATUSES = {
  "": "Todos",
  liberados: "Liberados",
  comprar: "Dá para comprar",
  trancados: "Trancados",
};
export const PACK_SORTS = {
  "": "Ordem do jogo",
  baratos: "Mais baratos",
  caros: "Mais caros",
  faltam: "Mais cartas faltando",
};
export const MIN_CARD_SEARCH = 2;

export type PackFilters = {
  q: string;
  status: keyof typeof PACK_STATUSES;
  missing: boolean;
  sort: keyof typeof PACK_SORTS;
};

const option = <T extends object>(options: T, value: string | null) =>
  (value !== null && value in options ? value : "") as keyof T;

export function packFilters(params: URLSearchParams): PackFilters {
  return {
    q: params.get("busca") ?? "",
    status: option(PACK_STATUSES, params.get("situacao")),
    missing: params.get("faltam") === "1",
    sort: option(PACK_SORTS, params.get("ordem")),
  };
}

export const NO_PACK_FILTERS: PackFilters = { q: "", status: "", missing: false, sort: "" };

export function packQuery(filters: PackFilters): Record<string, string> {
  return {
    busca: filters.q,
    situacao: filters.status,
    faltam: filters.missing ? "1" : "",
    ordem: filters.sort,
  };
}

export function cardsByPack(
  typed: string,
  cards: CardSummary[],
  packs: Pack[],
  language: Language,
) {
  const found = new Map<number, string[]>();
  if (plain(typed.trim()).length < MIN_CARD_SEARCH) return found;
  const names = new Map(
    cards
      .filter((card) => hasName(card, typed.trim()))
      .map((card) => [card.id, displayName(card, language)]),
  );
  for (const pack of packs) {
    const inPack = (pack.card_ids ?? []).flatMap((id) => names.get(id) ?? []);
    if (inPack.length > 0)
      found.set(
        pack.id,
        inPack.sort((one, other) => one.localeCompare(other, "pt-BR")),
      );
  }
  return found;
}

const SITUATIONS: Record<PackFilters["status"], (pack: ShopPack, balance: number) => boolean> = {
  "": () => true,
  liberados: (pack) => pack.available,
  comprar: (pack, balance) => pack.available && pack.price <= balance,
  trancados: (pack) => !pack.available,
};

const ORDERS: Record<PackFilters["sort"], ((one: ShopPack, other: ShopPack) => number) | null> = {
  "": null,
  baratos: (one, other) => one.price - other.price,
  caros: (one, other) => other.price - one.price,
  faltam: (one, other) => other.missing - one.missing,
};

export function shownPacks(
  packs: ShopPack[],
  filters: PackFilters,
  balance: number,
  byCard: Map<number, string[]>,
) {
  const name = plain(filters.q.trim());
  const shown = packs.filter(
    (pack) =>
      (name === "" || plain(pack.name).includes(name) || byCard.has(pack.id)) &&
      SITUATIONS[filters.status](pack, balance) &&
      (!filters.missing || pack.missing > 0),
  );
  const order = ORDERS[filters.sort];
  return order ? shown.toSorted(order) : shown;
}
