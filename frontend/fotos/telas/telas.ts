import type { Page } from "@playwright/test";
import { TABLES } from "../../e2e/linkTables.ts";

export type Screen = {
  name: string;
  path: string;
  user?: string;
  open?: (page: Page) => Promise<unknown>;
  answers?: Record<string, unknown>;
  replies?: unknown[];
  patch?: Record<string, (data: unknown) => unknown>;
  tall?: number;
  wait?: number;
  sizes?: [number, number][];
};

const mesa = (name: string, state: keyof typeof TABLES, open?: Screen["open"]): Screen => ({
  name: `mesa-${name}`,
  path: "/duelo/8",
  answers: { "/api/matches/8": TABLES[state] },
  open: async (page) => {
    await page.locator(".board").waitFor();
    await open?.(page);
  },
});

const materials = (name: string, steps: (keyof typeof TABLES)[], taps: string[] = []): Screen => ({
  ...mesa(name, "invocar", async (page) => {
    await page.getByRole("button", { name: /Extra/ }).first().click();
    await page.getByRole("button", { name: /Transcodificar.*Usar/ }).click();
    await page.getByRole("button", { name: "Fazer a Invocação-Link" }).click();
    for (const tap of taps)
      await page.locator(".monster-row, .extra-zones").getByRole("button", { name: tap }).click();
    await page.waitForTimeout(200);
  }),
  replies: steps.map((step) => TABLES[step]),
});

const zone = (page: Page, name: string) => page.getByRole("button", { name }).click();

export const SCREENS: Screen[] = [
  mesa("vazia", "vazia"),
  mesa("cheia", "cheia"),
  mesa("extra", "invocar", (page) => page.getByRole("button", { name: /Extra/ }).first().click()),
  materials("materias-0", ["materias0"]),
  materials("materias-1", ["materias0", "materias1"], ["Codificar Transmissor"]),
  materials(
    "materias-prontas",
    ["materias0", "materias1", "materiasProntas"],
    ["Codificar Transmissor", "Senhor Balanceamento"],
  ),
  mesa("zona-link", "zonaLink"),
  mesa("zona-link-principal", "zonaLinkPrincipal"),
  mesa("zona-link-duas", "zonaLinkDuas", (page) => zone(page, "Zona de Monstro Extra da direita")),
  mesa("zona-comum", "zonaComum"),
  mesa("corrente-3", "corrente3", (page) =>
    page.getByRole("button", { name: "Ver a mesa" }).click(),
  ),
  mesa("corrente-9", "corrente9"),
  mesa("ataque", "ataque"),
  mesa("selos", "selos"),
  mesa("detalhe", "cheia", async (page) => {
    const card = page.locator(".extra-zones").getByRole("button", { name: /^Decodificar/ });
    await card.dispatchEvent("pointerdown");
    await page.waitForTimeout(700);
    await card.dispatchEvent("pointerup");
    if (!(await page.locator(".detail-now").isVisible())) await card.click();
    await page.waitForTimeout(300);
  }),
  mesa("pendulo", "pendulo"),
  mesa("rival", "rival"),
  mesa("sem-link", "semLink"),
  mesa("resultado", "fim"),
  {
    name: "replay",
    path: "/duelo/8/replay",
    answers: {
      "/api/matches/8/replay": {
        id: 8,
        turn: 5,
        turns: 9,
        you: 1,
        players: TABLES.cheia.players,
        frames: [{ step: 1, view: TABLES.cheia.view }],
      },
    },
    open: (page) => page.locator(".board").waitFor(),
  },
  {
    name: "abertura",
    path: "/loja?epoca=vrains",
    open: async (page) => {
      await page
        .getByRole("button", { name: /^(Comprar|Abrir)/ })
        .first()
        .click();
      await page.getByRole("button", { name: /Virar todas/ }).click();
      await page.waitForTimeout(1200);
    },
  },
  mesa("fim", "fim", (page) =>
    page.getByRole("dialog").getByRole("button", { name: /mesa/i }).click(),
  ),
  { name: "inicio-fora", path: "/", user: "" },
  { name: "entrar", path: "/entrar", user: "" },
  { name: "cadastro", path: "/cadastro", user: "" },
  { name: "inicio-novo", path: "/", user: "novo" },
  { name: "jogar", path: "/jogar" },
  { name: "personagens", path: "/personagens?epoca=vrains" },
  { name: "personagens-novo", path: "/personagens?epoca=vrains", user: "novo" },
  { name: "loja", path: "/loja?epoca=vrains" },
  { name: "loja-todas", path: "/loja" },
  { name: "colecao", path: "/colecao?epoca=vrains" },
  { name: "por-pacote", path: "/colecao/pacotes?epoca=vrains" },
  { name: "cartas", path: "/cartas?epoca=vrains&categoria=Link" },
  { name: "decks", path: "/decks" },
  { name: "conversor", path: "/loja/conversor" },
  { name: "salas", path: "/salas" },
  { name: "desafios", path: "/desafios" },
  { name: "perfil", path: "/perfil" },
  { name: "replays", path: "/replays" },
  {
    name: "filtros",
    path: "/cartas?epoca=vrains&categoria=Link&seta=5",
    open: async (page) => {
      await page.getByRole("button", { name: /^Filtros/ }).click();
      await page.getByRole("group", { name: "Setas de Link" }).scrollIntoViewIfNeeded();
    },
  },
  {
    name: "filtros-vazio",
    path: "/cartas?epoca=dm&seta=5",
    open: (page) => page.getByText(/Nenhuma carta/).waitFor(),
  },
  {
    name: "carta",
    path: "/cartas?epoca=vrains&categoria=Link&busca=firewall dragon",
    open: async (page) => {
      await page
        .getByRole("button", { name: /Dragão Firewall/ })
        .first()
        .click();
      await page.waitForTimeout(400);
    },
  },
  {
    name: "editor",
    path: "/decks/13",
    open: (page) =>
      page
        .getByRole("heading", { name: /Main Deck/ })
        .first()
        .waitFor(),
  },
  {
    name: "editor-extra",
    path: "/decks/13",
    open: async (page) => {
      const extra = page.locator("h2, h3, h4", { hasText: /^Link/ }).first();
      await extra.waitFor();
      await extra.evaluate((title) =>
        title.scrollIntoView({ block: "start", behavior: "instant" }),
      );
    },
  },
  {
    name: "editor-verso",
    path: "/decks/13",
    open: async (page) => {
      await page.getByRole("button", { name: "Verso" }).click();
      await page
        .getByRole("dialog")
        .getByRole("button", { name: /^VRAINS/ })
        .click();
    },
  },
  {
    name: "copiar-deck",
    path: "/decks",
    open: async (page) => {
      await page.getByRole("button", { name: "Copiar deck de personagem" }).click();
      await page
        .getByRole("dialog")
        .getByRole("button", { name: /^VRAINS/ })
        .click();
    },
  },
  {
    name: "avatar",
    path: "/perfil",
    open: async (page) => {
      await page.getByRole("button", { name: /avatar/i }).click();
      await page
        .getByRole("dialog")
        .getByRole("button", { name: /^VRAINS/ })
        .click();
    },
  },
  {
    name: "sala-criar",
    path: "/salas",
    open: async (page) => {
      await page.getByLabel("Limite de época").selectOption("arcv");
      await page.getByLabel("Limite de época").scrollIntoViewIfNeeded();
    },
  },
  {
    name: "duelar",
    path: "/personagens?epoca=vrains&duelar=hanoi",
    open: (page) => page.getByRole("dialog").waitFor(),
  },
  {
    name: "campeonatos",
    path: "/desafios",
    patch: {
      "/api/missions": (data) => {
        const goals = [
          ["cacada_na_rede", "Caçada na LINK VRAINS", 5],
          ["torre_de_hanoi", "Torre de Hanoi", 10],
          ["ultima_batalha_da_rede", "Última batalha da rede", 15],
        ] as const;
        const reward = "Carta Super rara";
        return [
          ...(data as object[]),
          ...goals.map(([id, name, target]) => ({
            id,
            name,
            goal: `Vencer ${target} duelos do VRAINS`,
            reward,
            progress: 3,
            target,
            done: false,
            repeats: false,
            era: "vrains",
          })),
        ];
      },
    },
    open: async (page) => {
      const tab = page.getByRole("button", { name: /^VRAINS/ });
      await tab.click();
      await tab.evaluate((button) =>
        button.scrollIntoView({ block: "center", behavior: "instant" }),
      );
    },
  },
  {
    name: "inicio-novidade",
    path: "/",
  },
  {
    name: "admin-era",
    path: "/admin/jogo",
    patch: {
      "/api/admin/settings": (list) => [
        {
          key: "vrains_era",
          version: 0,
          value: { access: "admins" },
          default: { access: "off" },
          changed_by: null,
          changed_at: null,
        },
        ...(list as object[]),
      ],
    },
  },
];
