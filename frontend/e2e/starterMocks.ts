import { expect, type Page } from "@playwright/test";
import { apiError } from "./support.ts";
import { ERA_CHARACTERS, ERA_DATA } from "./eraMocks.ts";
import type { OpenState } from "./layoutMocks.ts";

const starter = (
  era: string,
  name: string,
  owner: string,
  mechanic: string,
  steps: string[],
  cover: number[],
  received = false,
) => ({ era, name, owner, mechanic, steps, cover, received });

export const STARTERS = [
  starter(
    "gx",
    "Heróis e Fusão",
    "Jaden",
    "Junte dois heróis com a Polimerização, e a Fusão sai do Extra Deck.",
    [
      "Tenha dois heróis na mão ou no campo.",
      "Jogue a Polimerização e escolha a Fusão no Extra Deck.",
      "Ataque: o Homem-Alado das Chamas tira PV pelo monstro que derruba.",
    ],
    [61204971, 35809262, 20721928],
    true,
  ),
  starter(
    "5ds",
    "Sucata e Sincro",
    "Yusei",
    "Some um Regulador a outro monstro, e um Sincro sai do Extra Deck.",
    [
      "Invoque o Sucata Sincron: ele traz do Cemitério um monstro de Nível 2 ou menos.",
      "Some os Níveis dos dois e chame um Sincro desse Nível.",
      "Quando a soma der 8, o Dragão da Poeira Estelar protege o seu campo.",
    ],
    [63977008, 60800381, 44508094],
  ),
  starter(
    "arcv",
    "Olhos Anômalos",
    "Yuya",
    "Duas Escalas na mesa, e a mão inteira desce de uma vez.",
    [
      "Antes de baixar monstros, ponha o Mago Observador das Estrelas e o do Tempo nas Zonas de Pêndulo.",
      "Faça a Invocação-Pêndulo: os monstros de Nível 2 a 7 da sua mão descem juntos.",
      "Os Pêndulos derrubados vão para o Extra Deck e voltam na próxima Invocação-Pêndulo.",
    ],
    [1094415058, 1016178681, 1020409757],
  ),
];

export const STARTER_DATA = {
  ...ERA_DATA,
  "/api/characters": { characters: ERA_CHARACTERS, starters: STARTERS },
  "/api/starter_decks": { deck_id: 9 },
};

export const FULL = "Você chegou ao limite de 50 decks: apague um para receber este.";

export const refuseDeck = async (page: Page) => {
  await page.route("**/api/starter_decks", (route) => route.fulfill(apiError(422, FULL)));
  await page.getByRole("button", { name: "Receber o deck" }).click();
  await expect(page.getByRole("alert")).toHaveText(FULL);
};

export const receiveDeck = async (page: Page) => {
  await page.getByRole("button", { name: "Receber o deck" }).click();
  await expect(page.getByRole("dialog", { name: "Deck recebido" })).toBeVisible();
};

export const STARTER_STATES: OpenState[] = [
  {
    name: "Deck inicial da época esperando na aba",
    path: "/personagens?epoca=arcv",
    overrides: STARTER_DATA,
    open: (page) => expect(page.getByRole("button", { name: "Receber o deck" })).toBeVisible(),
  },
  {
    name: "Deck inicial recusado, com os decks da conta cheios",
    path: "/personagens?epoca=arcv",
    overrides: STARTER_DATA,
    open: refuseDeck,
  },
  {
    name: "Deck inicial recebido, com os três passos",
    path: "/personagens?epoca=arcv",
    overrides: STARTER_DATA,
    open: receiveDeck,
  },
];
