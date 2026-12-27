import type { HandCard, View } from "./api.ts";

export const GRAVE = 16;
export const BANISHED = 32;
export const EXTRA = 64;

type PileLocation = typeof GRAVE | typeof BANISHED | typeof EXTRA;

export type PileCard = { card: HandCard; place: string };

type Words = { label: string; title: string; empty: string };

export type Pile = Words & { key: string; team: number; location: number; cards: PileCard[] };

export const pileAt = (team: number, location: number) => `${team}-${location}`;

const YOURS: Record<PileLocation, Words> = {
  [GRAVE]: { label: "Cemitério", title: "Seu cemitério", empty: "Seu cemitério está vazio." },
  [BANISHED]: {
    label: "Banidas",
    title: "Suas cartas banidas",
    empty: "Você não tem cartas banidas.",
  },
  [EXTRA]: { label: "Extra", title: "Seu Extra", empty: "Seu Extra está vazio." },
};

const wordsOf = (name: string): Record<PileLocation, Words> => ({
  [GRAVE]: {
    label: "Cemitério",
    title: `Cemitério de ${name}`,
    empty: `O cemitério de ${name} está vazio.`,
  },
  [BANISHED]: {
    label: "Banidas",
    title: `Cartas banidas de ${name}`,
    empty: `${name} não tem cartas banidas.`,
  },
  [EXTRA]: {
    label: "Extra à vista",
    title: `Extra à vista de ${name}`,
    empty: `${name} não tem carta à vista no Extra.`,
  },
});

export function pilesOf(view: View, names: string[]): Pile[] {
  return view.sides.flatMap((side) => {
    const { team } = side;
    const words = team === view.you ? YOURS : wordsOf(names[team] ?? "Duelista");
    const pile = (location: PileLocation, cards: HandCard[], first = 0): Pile => {
      const key = pileAt(team, location);
      const newestFirst = cards
        .map((card, index) => ({ card, place: `${key}-${first + index}` }))
        .reverse();
      return { ...words[location], key, team, location, cards: newestFirst };
    };
    const extra = side.extra_cards ?? side.extra_up ?? [];
    return [
      pile(GRAVE, side.grave),
      pile(BANISHED, side.banished),
      pile(EXTRA, extra, side.extra - extra.length),
    ];
  });
}

export const usableIn = (pile: Pile, actionable = new Set<string>()) =>
  pile.cards.filter((item) => item.card.code && actionable.has(item.place));
