import type { CardDetail } from "./api.ts";

const RULES: [(card: CardDetail) => unknown, string][] = [
  [(card) => card.link, "Monstro Link não tem DEF: não vai para a defesa nem vira para baixo."],
  [
    (card) => card.text?.includes("Extra Monster Zone"),
    "Neste jogo, a Zona de Monstros Adicional só existe em duelo com Link.",
  ],
  [
    (card) => card.text?.includes("the other in your opponent's Field Zone"),
    "Neste jogo só um Campo fica com a face para cima: o do oponente entra, sai, e fica o seu.",
  ],
];

export const tableRules = (card: CardDetail) =>
  RULES.flatMap(([applies, text]) => (applies(card) ? [text] : []));
