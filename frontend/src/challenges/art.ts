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
  reino_dos_duelistas: 15259703,
  batalha_da_cidade: 10000020,
  grande_campeonato_kaibacorp: 89631139,
  torneio_slifer_red: 58932615,
  torneio_ra_yellow: 42941100,
  torneio_obelisk_blue: 511002991,
  copa_da_fortuna: 44508094,
  eliminatorias_do_grande_premio: 60800381,
  final_do_grande_premio: 1024696097,
  eliminatorias_do_carnaval: 1069610924,
  semifinais_do_carnaval: 1093717133,
  final_do_carnaval: 1056840427,
  campeonato_de_maiami: 1016178681,
  batalha_real_de_maiami: 1016195942,
  copa_da_amizade: 1082044279,
  copa_do_duelo_rapido: 1861629,
  cacada_aos_ignis: 11738489,
  final_do_link_vrains: 5043010,
  campeonato_de_domingo: 89943723,
  carta_da_semana: 55144522,
  visitante_do_abismo: 78371393,
  antes_da_academia: 70781052,
  antes_da_estrada: 46986414,
  antes_dos_numeros: 70095154,
  sem_fio: 77585513,
  desconectado: 78193831,
  fossil_vivo: 42009836,
  varrida: 38033121,
  sinal_do_futuro: 41999284,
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
