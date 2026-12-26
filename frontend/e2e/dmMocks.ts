import { DECK, PACKS, SHOP } from "./layoutMocks.ts";
import { ERA_CARDS, ERA_CHARACTERS, ERA_DATA, ERA_PACKS } from "./eraMocks.ts";
import { STARTERS } from "./starterMocks.ts";

const HERO = {
  ...ERA_CARDS[0],
  id: 5,
  code: 35809262,
  name: "Elemental HERO Flame Wingman",
  name_pt: "Homem-Alado das Chamas, o HERÓI do Elemento",
  race: "Warrior",
  monster_types: ["Fusion", "Effect"],
  era: "gx",
};

const CARDS = [
  ...ERA_CARDS.map((card) => (card.era === "gx" ? { ...card, era: "dm" } : card)),
  HERO,
];

const DM_PACKS = [
  ...ERA_PACKS.map((pack) => (pack.era === "gx" ? { ...pack, era: "dm" } : pack)),
  {
    ...PACKS[7],
    name: "Beginner Traps",
    era: "dm",
    card_count: 1,
    card_ids: [1],
    hint: "Chegue ao nível 5.",
    available: false,
  },
  {
    ...PACKS[8],
    name: "Poder dos Heróis",
    era: "gx",
    card_count: 1,
    card_ids: [5],
    hint: null,
    available: true,
  },
];

const [LEGEND] = ERA_CHARACTERS;
const CHARACTERS = [
  { ...LEGEND, id: "tea", name: "Téa", era: "dm", bonus: 40, wins: 1, status: "beaten" },
  { ...LEGEND, id: "mokuba", name: "Mokuba", era: "dm", position: 2, bonus: 82 },
  { ...LEGEND, id: "chumley", name: "Chumley", era: "gx", bonus: 40 },
  ...ERA_CHARACTERS.slice(1),
];

const DM_STARTER = {
  era: "dm",
  name: "Mago e Cavaleiro",
  owner: "Yugi",
  mechanic: "Monstros fortes, tributos e magias clássicas.",
  steps: [
    "Baixe um monstro de Nível 4 por turno e segure o campo.",
    "Ofereça um ou dois deles como tributo para chamar um monstro maior.",
    "Abra caminho com as magias e ataque com o Mago Negro.",
  ],
  cover: [38033121, 46986414, 66889139],
  received: false,
};

const { meta } = ERA_DATA["/api/collection"];
const progress = (id: string, owned: number, cards: number) => ({
  id,
  owned,
  cards,
  percent: Math.floor((owned * 1000) / cards) / 10,
});

export const DM_DATA = {
  ...ERA_DATA,
  "/api/cards": CARDS,
  "/api/cards/5": { ...HERO, ...ERA_DATA["/api/cards/details"][1] },
  "/api/packs": DM_PACKS,
  "/api/shop": {
    ...SHOP,
    packs: DM_PACKS.map((pack, index) => ({ ...SHOP.packs[index % 4], ...pack, card_count: 64 })),
  },
  "/api/collection": {
    ...ERA_DATA["/api/collection"],
    meta: {
      ...meta,
      packs: DM_PACKS.map((pack, index) => ({
        ...meta.packs[index % meta.packs.length],
        id: pack.id,
      })),
      eras: [progress("dm", 700, 2072), progress("gx", 400, 1525), ...meta.eras.slice(1)],
    },
  },
  "/api/rooms": [{ ...ERA_DATA["/api/rooms"][0], max_era: "dm" }],
  "/api/rooms/ABC234": { ...ERA_DATA["/api/rooms/ABC234"], max_era: "dm" },
  "/api/characters": { characters: CHARACTERS, starters: [DM_STARTER, ...STARTERS] },
  "/api/decks": [
    { ...DECK, counts: { main: 40, extra: 3 }, valid: true, era: "dm", name: "Magos de sempre" },
    { ...DECK, id: 8, name: "Heróis", counts: { main: 40, extra: 11 }, valid: true, era: "gx" },
    { ...DECK, id: 9, name: "Pêndulo", counts: { main: 40, extra: 2 }, valid: true, era: "arcv" },
  ],
};

export const DM_PAGES: [string, string][] = [
  ["/", "Início com a novidade"],
  ["/personagens?epoca=dm", "Personagens"],
  ["/personagens?epoca=gx&duelar=chumley", "Personagens com o deck"],
  ["/jogar", "Jogar"],
  ["/salas", "Salas com limite de época"],
  ["/salas/ABC234", "Sala com limite de época"],
  ["/loja", "Loja"],
  ["/loja?epoca=dm", "Loja no DM"],
  ["/loja/conversor", "Conversor de cartas"],
  ["/cartas?carta=5", "Cartas"],
  ["/colecao", "Coleção"],
  ["/colecao/pacotes?epoca=dm", "Coleção por pacote"],
  ["/colecao?pacote=1&ver=todas", "Coleção com o pacote aberto"],
  ["/decks", "Decks"],
];
