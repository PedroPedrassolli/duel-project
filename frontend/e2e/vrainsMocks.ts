import { expect, type Page } from "@playwright/test";
import type { CardSummary } from "../src/catalog/api.ts";
import { ERAS } from "../src/eras/eras.ts";
import {
  challenge,
  copyDeck,
  ERA_CARDS,
  ERA_DATA,
  mission,
  progress,
  RECIPES,
  rival,
  row,
  starter,
  STARTERS,
  TEXTS,
} from "./eraMocks.ts";
import { DECK, PACKS, PROFILE, ROOM, SHOP, type OpenState } from "./layoutMocks.ts";

export const ALL_ERAS = ERAS.map(({ id }) => id);

const link = (id: number, code: number, name: string, name_pt: string, more: object) => ({
  id,
  code,
  name,
  name_pt,
  image: code,
  card_type: "Monster" as const,
  attribute: "DARK",
  race: "Cyberse",
  monster_types: ["Link", "Effect"],
  atk: 2300,
  era: "vrains" as const,
  ...more,
});

const LINKS: CardSummary[] = [
  link(21, 1861629, "Decode Talker", "Decodificar Transmissor", { link: 3, arrows: 0x85 }),
  link(22, 11738489, "The Arrival Cyberse @Ignister", "A Chegada Ciberso @Ignister", {
    link: 6,
    arrows: 0x1af,
    atk: 0,
    banlist: "limited",
  }),
  link(23, 60303245, "Link Spider", "Aranha Link", { link: 1, arrows: 0x2, atk: 1000 }),
  link(24, 5043010, "Firewall Dragon", "Dragão Firewall", {
    link: 4,
    arrows: 0xaa,
    attribute: "LIGHT",
    banlist: "limited",
    atk: 2500,
  }),
  ...Array.from({ length: 12 }, (_, index) =>
    link(30 + index, 70000 + index, `Code Talker ${index}`, `Transmissor de Código ${index}`, {
      link: 1 + (index % 5),
      arrows: [0x2, 0x5, 0x85, 0xaa, 0x1ab][index % 5],
    }),
  ),
];
const CARDS = [...ERA_CARDS, ...LINKS];

const RIVALS = [
  "Cavaleiro de Hanoi",
  "Akira Zaizen",
  "Brave Battler",
  "Ghost Gal",
  "The Gore",
  "Blue Angel",
  "Ai",
  "Blue Maiden",
  "Specter",
  "Soulburner",
  "Varis",
  "Playmaker",
];
const RIVAL_IDS = [
  "hanoi",
  "akira_zaizen",
  "brave_battler",
  "ghost_gal",
  "gore",
  "blue_angel",
  "ai",
  "blue_maiden",
  "specter",
  "soulburner",
  "varis",
  "playmaker",
];
const GROUPS = [
  { id: "link_vrains", name: "Avatares da LINK VRAINS", short: "LINK VRAINS" },
  { id: "ignis", name: "A caçada aos Ignis", short: "Ignis" },
];

const trail = (beaten: number) =>
  RIVALS.map((name, index) =>
    rival(RIVAL_IDS[index]!, name, "vrains", index + 1, {
      group: GROUPS[index < 6 ? 0 : 1],
      signature: LINKS[index % LINKS.length],
      bonus: 1150 + index * 115,
      deck: "Magos de Chamas Cibersos",
      ...(index < beaten
        ? { status: "beaten", wins: index + 1 }
        : index > beaten && {
            status: "locked",
            unlock_hint: `Vença ${RIVALS[index - 1]} para liberar.`,
          }),
    }),
  );

const PACK_ROWS: [string, string | null, number][] = [
  ["Rede Cibersa 1", null, 21],
  [
    "Cruzada e Sinfonia",
    "Tenha 50% das cartas de Legado do Mundo (você tem 12%) ou chegue ao nível 10.",
    24,
  ],
  ["Casa dos Dragões", "Complete Final do LINK VRAINS ou chegue ao nível 35.", 22],
  ["Bandeira da Rede", "Tenha 60% das cartas do VRAINS, ou 40 desafios, ou o nível 50.", 23],
];
const NEW_PACKS = PACK_ROWS.map(([name, hint, card], index) => ({
  ...PACKS[10 + index],
  name,
  era: "vrains",
  price: 250,
  card_count: 64,
  card_ids: [card],
  hint,
  available: hint === null,
}));

const MISSIONS = [
  mission(
    "copa_do_duelo_rapido",
    "Copa do Duelo Rápido",
    "Vencer 5 duelos do VRAINS",
    "Abre Alta Velocidade na loja",
    { era: "vrains", target: 5 },
  ),
  mission(
    "cacada_aos_ignis",
    "Caçada aos Ignis",
    "Vencer 10 duelos do VRAINS",
    "Abre Salões de Rocha na loja",
    { era: "vrains", target: 10 },
  ),
  mission(
    "final_do_link_vrains",
    "Final do LINK VRAINS",
    "Vencer 15 duelos do VRAINS",
    "Abre Casa dos Dragões na loja",
    { era: "vrains", target: 15 },
  ),
  mission(
    "sem_fio",
    "Sem fio",
    "Vencer 3 duelistas do VRAINS com um deck só com cartas de DM e GX",
    "Abre Lendas Conectadas na loja",
    { eras: true },
  ),
  mission(
    "desconectado",
    "Desconectado",
    "Vencer Playmaker com um deck só com cartas de DM e GX",
    "Dá uma Ultra rara do VRAINS",
    { eras: true, target: 1 },
  ),
  mission(
    "sinal_do_futuro",
    "Sinal do futuro",
    "Vencer um duelista do GX em até 7 turnos com um deck do VRAINS",
    "Dá uma Super rara do VRAINS",
    { eras: true, target: 1 },
  ),
];

const details = Object.fromEntries(LINKS.map((card) => [card.id, TEXTS]));
const collection = ERA_DATA["/api/collection"];
const challenges = ERA_DATA["/api/challenges"];
const shop = ERA_DATA["/api/shop"];
const characters = ERA_DATA["/api/characters"];

export const VRAINS_DATA = {
  ...ERA_DATA,
  "/api/cards": CARDS,
  "/api/cards/details": { ...ERA_DATA["/api/cards/details"], ...details },
  ...Object.fromEntries(LINKS.map((card) => [`/api/cards/${card.id}`, { ...card, ...TEXTS }])),
  "/api/packs": [...ERA_DATA["/api/packs"], ...NEW_PACKS],
  "/api/shop": {
    ...shop,
    packs: [
      ...shop.packs,
      ...NEW_PACKS.map((pack, index) => ({ ...SHOP.packs[index % 4], ...pack })),
    ],
  },
  "/api/shop/converter": {
    min: 10,
    max: 99,
    cards: CARDS.map((card) => ({ card_id: card.id, quantity: 6, kept: 1 })),
  },
  "/api/missions": [...ERA_DATA["/api/missions"], ...MISSIONS],
  "/api/challenges": {
    ...challenges,
    eras: {
      done: 1,
      total: 5,
      challenges: [
        ...challenges.eras.challenges,
        challenge(229, "Ter um monstro em cada zona que um Link seu aponta, duas ou mais"),
        challenge(233, 'Invocar três "Transmissor" diferentes no mesmo duelo e vencer'),
        challenge(235, "Vencer um duelista do VRAINS com um deck só com cartas de DM e GX"),
      ],
    },
  },
  "/api/rooms/ABC234": { ...ROOM, max_era: "arcv" },
  "/api/collection": {
    data: [
      ...collection.data,
      ...LINKS.map((card) => ({
        card_id: card.id,
        quantity: 3,
        obtained_at: "2027-01-02T12:00:00Z",
        new: card.id === 21,
      })),
    ],
    meta: {
      total: { owned: 1504, cards: 10456, percent: 14.3 },
      packs: [
        ...collection.meta.packs,
        ...NEW_PACKS.map(({ id }) => ({ id, owned: 16, cards: 64, percent: 25 })),
      ],
      eras: [...collection.meta.eras, progress("vrains", 300, 2048)],
    },
  },
  "/api/characters": {
    characters: [...characters.characters, ...trail(3)],
    starters: [
      ...STARTERS,
      starter(
        "vrains",
        "Ciclone de Dados",
        "Playmaker",
        "Mande dois monstros do campo ao Cemitério, e um Link sai do Extra Deck.",
        [
          "Encha o campo: a Secretária Cópia desce da mão de graça quando você já tem um Ciberso.",
          "Mande dois Cibersos ao Cemitério e chame o Bot de Mel, um Link 2.",
          "O Bot de Mel vale por dois: some mais um monstro de efeito e chame o Decodificar Transmissor.",
        ],
        [63528891, 1861629, 34472920],
      ),
    ],
  },
  "/api/decks": [
    ...ERA_DATA["/api/decks"],
    {
      ...DECK,
      id: 9,
      name: "Ciclone de Dados",
      counts: { main: 40, extra: 15 },
      valid: true,
      era: "vrains",
    },
  ],
  "/api/decks/9": {
    ...DECK,
    id: 9,
    name: "Ciclone de Dados",
    valid: true,
    cards: [row(1, "main", 3), ...LINKS.slice(0, 15).map((card) => row(card.id, "extra", 1))],
  },
};

const beatenRivals = trail(12);
const vrainsRecipes = {
  ...RECIPES,
  "/api/characters": {
    characters: [...RECIPES["/api/characters"].characters, ...beatenRivals],
    starters: [],
  },
  "/api/characters/recipes": [
    ...RECIPES["/api/characters/recipes"],
    ...beatenRivals.map(({ id }, index) => ({ id, cards: 48, owned: 48 - index * 4 })),
  ],
  ...Object.fromEntries(
    beatenRivals.map(({ id }, index) => [
      `/api/characters/${id}/recipe`,
      { cards: 48, owned: 48 - index * 4, missing: [] },
    ]),
  ),
};

const beatenEras = { dm: 24, gx: 26, "5ds": 10, zexal: 10, arcv: 12 };

const fullAvatars = [
  ...PROFILE.avatars,
  ...Object.entries(beatenEras).flatMap(([era, count]) =>
    Array.from({ length: count }, (_, index) => ({
      key: `character:${era}-${index}`,
      label: `Rival ${index + 1}`,
      era,
      image: 46986414,
      unlocked: true,
    })),
  ),
  ...trail(3).map(({ id, name, era, status, signature }) => ({
    key: `character:${id}`,
    label: name,
    era,
    image: signature?.code,
    unlocked: status === "beaten",
  })),
];

export const VRAINS_PAGES: [string, string][] = [
  ["/", "Início com a novidade"],
  ["/personagens?epoca=vrains", "Personagens"],
  ["/personagens?epoca=vrains&grupo=ignis", "Personagens do segundo grupo"],
  ["/personagens?epoca=vrains&duelar=ghost_gal", "Personagens com o deck"],
  ["/jogar", "Jogar"],
  ["/salas", "Salas com limite de época"],
  ["/salas/ABC234", "Sala com limite de época"],
  ["/loja", "Loja"],
  ["/loja?epoca=vrains", "Loja no VRAINS"],
  ["/loja/conversor", "Conversor de cartas"],
  ["/desafios", "Missões e desafios"],
  ["/cartas?epoca=vrains&carta=22", "Cartas com um Link aberto"],
  ["/colecao?epoca=vrains&carta=21", "Coleção com um Link aberto"],
  ["/colecao/pacotes?epoca=vrains", "Coleção por pacote no VRAINS"],
  ["/decks", "Decks"],
  ["/decks/9", "Deck com 15 Links"],
];

export async function openFilters(page: Page) {
  await page.getByRole("button", { name: /^Filtros/ }).click();
  const sheet = page.getByRole("dialog", { name: "Filtros" });
  for (const name of ["Seta para cima", "Seta para baixo à direita"])
    await sheet.getByRole("button", { name, exact: true }).click();
  await expect(sheet.getByRole("button", { name: "Limpar as setas" })).toBeEnabled();
  await sheet.evaluate((dialog) => dialog.scrollTo(0, 0));
  return sheet;
}

const filters = (name: string, path: string, chest = false): OpenState => ({
  name: `${name} com as setas marcadas no filtro`,
  path,
  overrides: VRAINS_DATA,
  open: async (page) => {
    const tab = page.getByRole("button", { name: /^Baú/ });
    if (chest && (await tab.isVisible())) await tab.click();
    await openFilters(page);
  },
});

export const VRAINS_STATES: OpenState[] = [
  filters("Cartas", "/cartas"),
  filters("Coleção", "/colecao"),
  filters("Baú do editor", "/decks/9", true),
  {
    name: "Copiar deck de personagem do VRAINS",
    path: "/decks",
    overrides: { ...VRAINS_DATA, ...vrainsRecipes },
    open: async (page) => {
      await copyDeck(page);
      await page.getByRole("button", { name: "VRAINS 12 de 12" }).click();
      await expect(page.getByRole("radio", { name: /Cavaleiro de Hanoi/ })).toBeVisible();
    },
  },
  {
    name: "Trocar avatar com as seis épocas",
    path: "/perfil",
    overrides: { ...VRAINS_DATA, "/api/me/profile": { ...PROFILE, avatars: fullAvatars } },
    open: async (page) => {
      await page.getByRole("button", { name: "Trocar avatar" }).click();
      await page.getByRole("button", { name: "VRAINS 3 de 12" }).click();
      await expect(page.getByText("Cavaleiro de Hanoi")).toBeVisible();
    },
  },
  {
    name: "Verso do deck com as seis épocas",
    path: "/decks/9",
    overrides: VRAINS_DATA,
    open: async (page) => {
      await page.getByRole("button", { name: "Verso" }).click();
      await page.getByRole("button", { name: "VRAINS 3 de 12" }).click();
      await expect(page.getByText("Vença para liberar")).toHaveCount(9);
    },
  },
  {
    name: "Sala até o Arc-V recusando o deck do VRAINS",
    path: "/salas/ABC234",
    overrides: VRAINS_DATA,
    open: async (page) => {
      await page.getByRole("button", { name: "Trocar deck" }).click();
      await page.getByRole("button", { name: "VRAINS 1 deck" }).click();
      await expect(page.getByText("e a sala só aceita até o Arc-V.")).toBeVisible();
    },
  },
];
