export type ChainWords = { title: string; verb: string; skip: string | null };

export function chainWords(forced: boolean, chained: boolean): ChainWords {
  if (forced)
    return { title: "Qual efeito obrigatório resolve primeiro?", verb: "Resolver", skip: null };
  if (chained) return { title: "Encadear?", verb: "Encadear", skip: "Não encadear" };
  return { title: "Ativar um efeito agora?", verb: "Ativar", skip: "Não ativar" };
}
