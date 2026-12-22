const ART: Record<string, number> = {
  jogar_2: 40640057,
  vencer_1: 35809262,
  magias_5: 24094653,
  invocacoes_normal_5: 21844576,
  personagens_2: 57116033,
  dano_de_batalha_8000: 89631139,
  destruir_8_em_batalha: 46986414,
  armadilhas_4: 44095762,
  vencer_3: 1546123,
  dano_20000: 74677422,
  ataques_diretos_8000: 20721928,
  invocacoes_especiais_6: 83764718,
  torneio_slifer_red: 58932615,
  torneio_ra_yellow: 42941100,
  torneio_obelisk_blue: 511002991,
  campeonato_de_domingo: 89943723,
  carta_da_semana: 55144522,
  visitante_do_abismo: 78371393,
  antes_da_estrada: 46986414,
  fossil_vivo: 42009836,
  varrida: 38033121,
  de_ponta_a_ponta: 24094653,
  extra_em_campo_3: 35809262,
  rival_do_futuro_1: 71625222,
};

const FALLBACK = 57116033;

export function missionArt(id: string): number {
  return ART[id] ?? FALLBACK;
}

export function hasArt(id: string): boolean {
  return id in ART;
}
