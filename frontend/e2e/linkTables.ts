type Json = Record<string, unknown>;
type Card = Json | null;
type Table = {
  mine?: {
    monsters?: Record<number, Card>;
    spells?: Record<number, Card>;
    hand?: number[];
    grave?: number[];
    lp?: number;
    locked?: number[][];
    extra?: Json[];
  };
  theirs?: {
    monsters?: Record<number, Card>;
    spells?: Record<number, Card>;
    hand?: number;
    grave?: number[];
    lp?: number;
    locked?: number[][];
  };
  view?: Json;
  state?: Json;
};

const DUEL = {
  id: 8,
  status: "dueling",
  winner_team: null,
  finish_reason: null,
  seq: 217,
  you: 1,
  room_code: null,
  deadline_at: null,
  turn_time_left: 0,
  ends_at: null,
  chain_mode: "auto",
  self_chain: false,
  choose_order: false,
  rewards: null,
  character: "varis",
  players: [
    {
      team: 0,
      nickname: "Varis",
      avatar: { key: "character:varis", image: 31833038 },
      sleeve: "personagem:varis",
      sleeve_image: 31833038,
    },
    { team: 1, nickname: "Pedrassolli", sleeve: "original" },
  ],
  frames: [],
  view: {
    you: 1,
    links: true,
    turn: 6,
    turn_team: 1,
    phase: "main1",
    sides: [
      {
        team: 0,
        lp: 8000,
        deck: 28,
        extra: 11,
        hand: [],
        monsters: [null, null, null, null, null, null, null],
        spells: [null, null, null, null, null],
        grave: [],
        banished: [],
      },
      {
        team: 1,
        lp: 5300,
        deck: 31,
        extra: 14,
        hand: [],
        monsters: [null, null, null, null, null, null, null],
        spells: [null, null, null, null, null],
        grave: [],
        banished: [],
        extra_cards: [
          { code: 6622715 },
          { code: 40669071 },
          { code: 15844566 },
          { code: 46947713 },
          { code: 46947713 },
          { code: 33897356 },
          { code: 53413628 },
          { code: 86066372 },
          { code: 61245672 },
          { code: 59859086 },
          { code: 59859086 },
          { code: 88093706 },
          { code: 11674673 },
          { code: 41999284 },
        ],
      },
    ],
    waiting_for: 1,
    events: [],
    chain: [],
  },
};

const C = {
  accesscode: 86066372,
  anesthrokket: 53266486,
  balancer: 8567955,
  booster: 12023931,
  borreload: 31833038,
  borrelguard: 68987122,
  codeGenerator: 30114823,
  codeTalker: 53413628,
  codec: 60018643,
  decode: 1861629,
  dotscaper: 18789533,
  electrumite: 24094258,
  firewall: 5043010,
  gadget: 645087,
  linkSpider: 98978921,
  magnarokket: 26655293,
  mining: 57160136,
  oddEyes: 16178681,
  quickLaunch: 31443476,
  romCloudia: 44956694,
  stargazer: 94415058,
  timegazer: 20409757,
  topologic: 5821478,
  transcode: 46947713,
  tripleBurst: 49725936,
  zeroboros: 66403530,
  quantum: 63533837,
  parallel: 71278040,
};

const ME = 1;
const RIVAL = 0;

const base = (): Json & { view: Json & { sides: (Json & { team: number })[] } } =>
  structuredClone(DUEL);

const monster = (code: number, atk: number, def = 0, more: Json = {}): Card => ({
  code,
  face_down: false,
  defense: false,
  atk,
  def,
  ...more,
});
const spell = (code: number): Card => ({ code, face_down: false, defense: false });
const set: Card = { face_down: true, defense: true };
const setSpell: Card = { face_down: true, defense: false };

const row = (size: number, cards: Record<number, Card> = {}) =>
  Array.from({ length: size }, (_, index) => cards[index] ?? null);

function table({ mine = {}, theirs = {}, view = {}, state = {} }: Table) {
  const duel = base();
  const links = view.links !== false;
  duel.view.sides = duel.view.sides.map((side) =>
    side.team === ME
      ? {
          ...side,
          monsters: row(links ? 7 : 5, mine.monsters),
          spells: row(5, mine.spells),
          hand: (mine.hand ?? [C.codec, C.romCloudia, C.mining, C.balancer]).map((code) => ({
            code,
          })),
          grave: (mine.grave ?? [C.dotscaper, C.codeTalker]).map((code) => ({ code })),
          lp: mine.lp ?? 8000,
          locked: mine.locked,
          ...(mine.extra && { extra_cards: mine.extra, extra: mine.extra.length }),
        }
      : {
          ...side,
          monsters: row(links ? 7 : 5, theirs.monsters),
          spells: row(5, theirs.spells),
          hand: Array.from({ length: theirs.hand ?? 3 }, () => ({ hidden: true })),
          grave: (theirs.grave ?? [C.booster, C.quickLaunch]).map((code) => ({ code })),
          lp: theirs.lp ?? 8000,
          locked: theirs.locked,
        },
  );
  Object.assign(duel.view, { turn: 5, turn_team: ME, phase: "main1", waiting_for: ME }, view);
  return { ...duel, ...state };
}

const at = (code: number, location: number, sequence: number, controller = ME) => ({
  code,
  controller,
  location,
  sequence,
});

const idle = (more: Json = {}): Json => ({
  type: "select_idlecmd",
  player: ME,
  to_bp: true,
  to_ep: true,
  can_shuffle: true,
  summonable: [at(C.romCloudia, 2, 1), at(C.balancer, 2, 3)],
  msetable: [at(C.romCloudia, 2, 1), at(C.balancer, 2, 3)],
  ssetable: [at(C.codec, 2, 0)],
  spsummonable: [],
  repositionable: [],
  activatable: [{ ...at(C.codec, 2, 0), client_mode: 0, description: 0, text: null }],
  ...more,
});

const FULL: Table = {
  mine: {
    monsters: {
      0: monster(C.codeGenerator, 1300, 500),
      2: monster(C.balancer, 1700, 1200, { defense: true }),
      3: monster(C.gadget, 1900, 300, { base_atk: 1400 }),
      5: monster(C.decode, 3300, 0, { base_atk: 2300 }),
    },
    spells: { 1: setSpell, 2: spell(C.codec), 3: setSpell },
    lp: 5300,
  },
  theirs: {
    monsters: {
      1: monster(C.magnarokket, 1800, 1200),
      2: monster(C.anesthrokket, 0, 2200, { defense: true }),
      4: set,
      5: monster(C.borreload, 3000),
    },
    spells: { 1: setSpell, 2: spell(C.quickLaunch) },
    lp: 6200,
  },
};

const FIELD_MONSTERS = {
  0: monster(C.codeGenerator, 1300, 500),
  2: monster(C.balancer, 1700, 1200),
  3: monster(C.gadget, 1400, 300),
  5: monster(C.codeTalker, 1300),
};

const FIELD: Table = { ...FULL, mine: { ...FULL.mine, monsters: FIELD_MONSTERS } };

const extraIndex = (code: number) => {
  const mine = base().view.sides.find((side) => side.team === ME);
  return (mine?.extra_cards as { code: number }[]).findIndex((card) => card.code === code);
};

const materials = (
  selectable: [number, number][],
  chosen: [number, number][],
  more: Json = {},
) => ({
  type: "select_unselect_card",
  player: ME,
  hint: 533,
  min: 1,
  max: 1,
  selectable: selectable.map(([code, zone]) => at(code, 4, zone)),
  unselectable: chosen.map(([code, zone]) => at(code, 4, zone)),
  cancelable: chosen.length === 0,
  finishable: false,
  ...more,
});

const GEN: [number, number] = [C.codeGenerator, 0];
const BAL: [number, number] = [C.balancer, 2];
const GAD: [number, number] = [C.gadget, 3];
const TALK: [number, number] = [C.codeTalker, 5];

const taken = (...zones: number[]) =>
  zones.reduce((flag, zone) => flag & ~(1 << zone), 0xffffffff) >>> 0;
const place = (code: number, zones: number[], suggested: [number, number]) => ({
  type: "select_place",
  player: ME,
  count: 1,
  flag: taken(...zones),
  placing: code,
  suggested: [ME, ...suggested],
});

const chainLink = (
  link: number,
  code: number,
  controller: number,
  location: number,
  sequence: number,
  more: Json = {},
) => ({
  link,
  code,
  controller,
  location,
  sequence,
  description: 0,
  text: null,
  ...more,
});

const chain = [
  chainLink(1, C.decode, ME, 4, 5),
  chainLink(2, C.quickLaunch, RIVAL, 8, 2),
  chainLink(3, C.borreload, RIVAL, 4, 5, {
    targets: [{ controller: ME, location: 4, sequence: 5 }],
  }),
];

const attack = [
  { id: 1, type: "attack", attacker: at(C.borreload, 4, 5, RIVAL), target: at(C.gadget, 4, 3) },
  {
    id: 2,
    type: "move",
    code: C.gadget,
    reason: 0x21,
    from: at(C.gadget, 4, 3),
    to: at(C.gadget, 16, 3),
  },
  { id: 3, type: "lp", kind: "damage", team: ME, amount: 1100 },
];

const withPrompt = (duel: Table, prompt: Json, view: Json = {}) =>
  table({ ...duel, view: { prompt, ...view } });

const summonable = (code: number) =>
  withPrompt(FIELD, idle({ spsummonable: [at(code, 64, extraIndex(code))] }));

const REWARDS = {
  lines: [
    { key: "base", label: "Vitória contra Varis", dp: 1150 },
    { key: "link", label: "3 Invocações-Link", dp: 60 },
    { key: "no_damage", label: "Venceu com mais de 5.000 PV", dp: 50 },
  ],
  cuts: [],
  daily: [
    { key: "daily_mission", label: "Missão de hoje: Invocar 3 monstros do Extra Deck", dp: 250 },
  ],
  challenge_prizes: [{ key: "challenge", label: "Desafio concluído", dp: 300 }],
  level_ups: [{ key: "level", label: "Nível 21", dp: 500 }],
  total: 2310,
  balance: 4450,
  level: 21,
  unlocked: { id: "ai", name: "Ai" },
  packs: ["Torre de Hanoi", "Dragões de Artilharia"],
  challenges: [{ number: 230, label: "Fazer 4 Invocações-Link num duelo" }],
};

export const TABLES = {
  vazia: table({ view: { turn: 1, prompt: idle({ to_bp: false }) } }),
  cheia: withPrompt(FULL, idle({ spsummonable: [at(C.transcode, 64, extraIndex(C.transcode))] })),
  invocar: summonable(C.transcode),
  materias0: withPrompt(FIELD, materials([GEN, BAL, GAD, TALK], [])),
  materias1: withPrompt(FIELD, materials([GEN, BAL, GAD], [TALK])),
  materiasProntas: withPrompt(FIELD, materials([GEN, GAD], [TALK, BAL], { finishable: true })),
  zonaLink: withPrompt(
    { ...FULL, mine: { ...FULL.mine, monsters: { 0: FIELD_MONSTERS[0], 3: FIELD_MONSTERS[3] } } },
    place(C.decode, [5], [4, 5]),
  ),
  zonaLinkPrincipal: withPrompt(
    {
      ...FULL,
      mine: { ...FULL.mine, monsters: { 4: FIELD_MONSTERS[0], 5: monster(C.firewall, 2500) } },
    },
    place(C.transcode, [1], [4, 1]),
  ),
  zonaLinkDuas: withPrompt(
    {
      mine: { monsters: { 4: FIELD_MONSTERS[0] }, spells: FULL.mine?.spells },
      theirs: { monsters: { 2: monster(C.magnarokket, 1800, 1200) } },
    },
    place(C.decode, [5, 6], [4, 5]),
  ),
  zonaComum: withPrompt(
    { ...FULL, mine: { ...FULL.mine, monsters: { 5: monster(C.decode, 2300) } } },
    place(C.balancer, [0, 1, 2, 3, 4], [4, 0]),
  ),
  zonaMagia: withPrompt(FULL, place(C.codec, [8, 12], [8, 4])),
  ligacaoMutua: withPrompt(
    {
      ...FULL,
      mine: {
        ...FULL.mine,
        monsters: {
          1: monster(C.firewall, 2500),
          2: monster(C.balancer, 1700, 1200),
          5: monster(C.firewall, 2500),
        },
      },
    },
    idle(),
  ),
  corrente3: table({
    ...FULL,
    view: {
      chain,
      prompt: {
        type: "select_chain",
        player: ME,
        forced: false,
        chains: [{ ...at(C.codec, 8, 2), text: null }],
      },
    },
  }),
  corrente9: table({
    ...FULL,
    view: {
      waiting_for: RIVAL,
      chain: Array.from({ length: 9 }, (_, index) => ({
        ...chain[index % 3],
        link: index + 1,
        negated: index === 8,
      })),
    },
  }),
  ataque: table({
    ...FULL,
    view: { turn: 6, turn_team: RIVAL, waiting_for: RIVAL, phase: "battle", events: attack },
  }),
  ataqueExtra: table({
    ...FULL,
    theirs: { ...FULL.theirs, monsters: { ...FULL.theirs?.monsters, 5: null }, lp: 5900 },
    view: {
      phase: "battle",
      waiting_for: RIVAL,
      events: [
        {
          id: 1,
          type: "attack",
          attacker: at(C.decode, 4, 5),
          target: at(C.borreload, 4, 5, RIVAL),
        },
        {
          id: 2,
          type: "move",
          code: C.borreload,
          reason: 0x21,
          from: at(C.borreload, 4, 5, RIVAL),
          to: at(C.borreload, 16, 2, RIVAL),
        },
        { id: 3, type: "lp", kind: "damage", team: RIVAL, amount: 300 },
      ],
    },
  }),
  selos: withPrompt(
    {
      ...FULL,
      mine: {
        ...FULL.mine,
        monsters: {
          ...FULL.mine?.monsters,
          5: monster(C.decode, 3300, 0, {
            base_atk: 2300,
            counters: 12,
            disabled: true,
            notes: ["Não pode ser destruído em batalha."],
          }),
          2: monster(C.topologic, 3000, 0, { counters: 3, owner: RIVAL }),
        },
      },
    },
    idle(),
  ),
  pendulo: withPrompt(
    {
      mine: {
        monsters: { 1: monster(C.oddEyes, 2500, 2000), 5: monster(C.electrumite, 1800) },
        spells: {
          0: { ...spell(C.stargazer), scale: 1 },
          4: { ...spell(C.timegazer), scale: 8 },
          2: setSpell,
        },
        hand: [C.oddEyes, C.codec, C.balancer],
      },
      theirs: FULL.theirs,
    },
    idle({
      spsummonable: [at(C.stargazer, 8, 0)],
      summonable: [],
      msetable: [],
      ssetable: [],
      activatable: [],
    }),
    { pendulum: true },
  ),
  equipadas: withPrompt(
    {
      mine: {
        ...FULL.mine,
        spells: { 1: { ...spell(C.codec), links: [{ team: ME, zone: "monsters", sequence: 5 }] } },
      },
      theirs: {
        ...FULL.theirs,
        spells: {
          2: { ...spell(C.quickLaunch), links: [{ team: RIVAL, zone: "monsters", sequence: 5 }] },
        },
      },
    },
    idle(),
  ),
  zonasTravadas: withPrompt(
    {
      mine: {
        ...FULL.mine,
        monsters: { 0: FIELD_MONSTERS[0] },
        locked: [
          [4, 2],
          [4, 5],
        ],
      },
      theirs: {
        ...FULL.theirs,
        monsters: { 1: monster(C.magnarokket, 1800, 1200) },
        locked: [
          [4, 3],
          [8, 0],
        ],
      },
    },
    idle(),
  ),
  penduloSemZona: withPrompt(
    {
      mine: {
        monsters: { 5: monster(C.balancer, 1700, 1200) },
        spells: { 0: { ...spell(C.stargazer), scale: 1 }, 4: { ...spell(C.timegazer), scale: 8 } },
        extra: [{ code: C.oddEyes, up: true }],
      },
      theirs: FULL.theirs,
    },
    idle(),
    { pendulum: true },
  ),
  rival: table({
    ...FULL,
    view: {
      turn: 6,
      turn_team: RIVAL,
      waiting_for: RIVAL,
      events: [
        { id: 1, type: "summon", kind: "special", ...at(C.borreload, 4, 5, RIVAL), position: 1 },
      ],
    },
  }),
  semLink: withPrompt(
    {
      mine: { ...FULL.mine, monsters: { ...FULL.mine?.monsters, 5: null } },
      theirs: { ...FULL.theirs, monsters: { ...FULL.theirs?.monsters, 5: null } },
    },
    idle(),
    { links: false },
  ),
  fim: table({
    ...FULL,
    view: { prompt: null },
    state: { status: "finished", winner_team: ME, finish_reason: "lp", rewards: REWARDS },
  }),
};
