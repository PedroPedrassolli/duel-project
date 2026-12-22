import type { CardSummary } from "../src/catalog/api.ts";
import { DECK, DETAIL } from "./layoutMocks.ts";

const monster = {
  card_type: "Monster" as const,
  attribute: "DARK",
  race: "Dragon",
  atk: 2500,
  def: 2000,
};

export const ERA_CARDS: CardSummary[] = [
  {
    ...monster,
    id: 1,
    name: "Dark Magician",
    name_pt: "Mago Negro",
    race: "Spellcaster",
    monster_types: ["Normal"],
    level: 7,
    era: "gx",
  },
  {
    ...monster,
    id: 2,
    name: "Stardust Dragon",
    name_pt: "Dragão da Poeira Estelar",
    monster_types: ["Synchro", "Effect"],
    level: 8,
    era: "5ds",
  },
  {
    ...monster,
    id: 3,
    name: "Number 39: Utopia",
    name_pt: "Número 39: Utopia",
    race: "Warrior",
    monster_types: ["Xyz", "Effect"],
    level: 4,
    era: "zexal",
  },
  {
    ...monster,
    id: 4,
    name: "Odd-Eyes Pendulum Dragon",
    name_pt: "Dragão Pêndulo de Olhos Anômalos",
    monster_types: ["Pendulum", "Effect"],
    level: 7,
    scale: 4,
    era: "arcv",
  },
];

const TEXTS = {
  text: "This card has a very long monster effect. ".repeat(8),
  text_pt: "Se este card batalhar um monstro do oponente, o dano de batalha é dobrado. ".repeat(5),
  packs: DETAIL.packs,
  source: "https://yugipedia.com/index.php?curid=338854",
};

const extras = Object.fromEntries(
  ERA_CARDS.map((card) => [
    card.id,
    card.scale === undefined
      ? TEXTS
      : {
          ...TEXTS,
          pendulum_text: "Once per turn, during your End Phase. ".repeat(6),
          pendulum_text_pt: "Uma vez por turno, durante a sua Fase Final. ".repeat(6),
        },
  ]),
);

const progress = (id: string, owned: number, cards: number) => ({
  id,
  owned,
  cards,
  percent: Math.floor((owned * 1000) / cards) / 10,
});

const row = (card_id: number, section: string, quantity: number) => ({
  card_id,
  section,
  quantity,
  destiny: false,
});

export const ERA_DATA = {
  "/api/cards": ERA_CARDS,
  "/api/cards/details": extras,
  ...Object.fromEntries(
    ERA_CARDS.map((card) => [`/api/cards/${card.id}`, { ...card, ...extras[card.id] }]),
  ),
  "/api/collection": {
    data: ERA_CARDS.map((card) => ({
      card_id: card.id,
      quantity: 3,
      obtained_at: "2026-12-22T12:00:00Z",
      new: false,
    })),
    meta: {
      total: { owned: 1204, cards: 8408, percent: 14.3 },
      packs: [],
      eras: [
        progress("gx", 1100, 3597),
        progress("5ds", 80, 1452),
        progress("zexal", 20, 1593),
        progress("arcv", 4, 1766),
      ],
    },
  },
  "/api/decks": [{ ...DECK, counts: { main: 40, extra: 2 }, valid: true, era: "arcv" }],
  "/api/decks/7": {
    ...DECK,
    valid: true,
    cards: [row(1, "main", 3), row(4, "main", 3), row(2, "extra", 1), row(3, "extra", 1)],
  },
};

export const ERA_PAGES: [string, string][] = [
  ["/cartas?carta=4", "Cartas"],
  ["/colecao?carta=4", "Coleção"],
  ["/decks", "Decks"],
  ["/decks/7", "Deck"],
];
