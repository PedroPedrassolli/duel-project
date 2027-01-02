import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import {
  EMPTY_FILTERS,
  cardText,
  filtersChanged,
  frame,
  imageUrl,
  levelText,
  matches,
  pendulumText,
  plain,
  sortCards,
  typeLine,
  visibleCards,
} from "./cards.ts";
import type { CardSummary } from "./api.ts";
import { ATTRIBUTES, label } from "./labels.ts";
import { filtersFromQuery, filtersQuery } from "./query.ts";

const cards: CardSummary[] = [
  {
    id: 1,
    name: "Dark Magician",
    name_pt: "Mago Negro",
    card_type: "Monster",
    attribute: "DARK",
    race: "Spellcaster",
    monster_types: ["Normal"],
    level: 7,
    atk: 2500,
    def: 2100,
  },
  {
    id: 2,
    name: "Pot of Greed",
    name_pt: "Pote da Ganância",
    card_type: "Spell",
    property: "Normal",
    banlist: "forbidden",
  },
  {
    id: 3,
    name: "The Wicked Avatar",
    card_type: "Monster",
    attribute: "DARK",
    race: "Fiend",
    monster_types: ["Effect"],
    level: 10,
    def: 0,
  },
  {
    id: 4,
    name: "Stardust Dragon",
    name_pt: "Dragão da Poeira Estelar",
    card_type: "Monster",
    attribute: "WIND",
    race: "Dragon",
    monster_types: ["Synchro", "Effect"],
    level: 8,
    atk: 2500,
    def: 2000,
  },
];
const names = (list: CardSummary[]) => list.map((card) => card.name);
const filter = (changes: Partial<typeof EMPTY_FILTERS>) =>
  names(cards.filter((card) => matches(card, { ...EMPTY_FILTERS, ...changes })));

test("busca pelo nome em português ou em inglês, sem acento e sem caixa", () => {
  assert.equal(plain("Dragão"), "dragao");
  assert.deepEqual(filter({ q: "DRAGAO" }), ["Stardust Dragon"]);
  assert.deepEqual(filter({ q: "magician" }), ["Dark Magician"]);
});

test("filtra por tipo, atributo, raça, tipo de monstro e nível", () => {
  assert.deepEqual(filter({ cardType: "Spell" }), ["Pot of Greed"]);
  assert.deepEqual(filter({ attribute: "DARK", race: "Fiend" }), ["The Wicked Avatar"]);
  assert.deepEqual(filter({ monsterType: "Effect", level: "8" }), ["Stardust Dragon"]);
});

test("a faixa de ATK deixa de fora quem tem ATK ?", () => {
  assert.deepEqual(filter({ atkMin: "2000" }), ["Dark Magician", "Stardust Dragon"]);
  assert.deepEqual(filter({ defMax: "0" }), ["The Wicked Avatar"]);
  assert.deepEqual(filter({ defMin: "2000", defMax: "2050" }), ["Stardust Dragon"]);
});

test("ordena pelo nome exibido e pelos números, com quem não tem valor no fim", () => {
  assert.deepEqual(names(sortCards(cards, EMPTY_FILTERS, "pt")), [
    "Stardust Dragon",
    "Dark Magician",
    "Pot of Greed",
    "The Wicked Avatar",
  ]);
  const byAtk = sortCards(cards, { ...EMPTY_FILTERS, sort: "atk", order: "desc" }, "en");
  assert.deepEqual(names(byAtk), [
    "Dark Magician",
    "Stardust Dragon",
    "Pot of Greed",
    "The Wicked Avatar",
  ]);
});

test("com o mesmo ATK, a ordem segue o nome nos dois sentidos", () => {
  const backwards = cards.toReversed();
  for (const order of ["asc", "desc"] as const) {
    const byAtk = sortCards(backwards, { ...EMPTY_FILTERS, sort: "atk", order }, "en");
    assert.deepEqual(names(byAtk).slice(0, 2), ["Dark Magician", "Stardust Dragon"]);
  }
});

test("o catálogo junta os filtros, o pacote e o que a tela quer guardar", () => {
  const shown = (options: Partial<Parameters<typeof visibleCards>[2]>, changes = {}) =>
    names(
      visibleCards(
        cards,
        { ...EMPTY_FILTERS, ...changes },
        { pack: "", language: "en", ...options },
      ),
    );
  const rarities = new Map([
    [1, "rare"],
    [2, "common"],
  ]);

  assert.equal(shown({}).length, 4);
  assert.deepEqual(shown({ pack: "7", rarities }), ["Dark Magician", "Pot of Greed"]);
  assert.deepEqual(shown({ pack: "7", rarities }, { cardType: "Spell" }), ["Pot of Greed"]);
  assert.deepEqual(shown({ pack: "7" }), [], "o pacote ainda está carregando");
  assert.deepEqual(shown({ keep: (card) => card.id === 4 }), ["Stardust Dragon"]);
  assert.deepEqual(shown({ keep: (card) => card.id === 4 }, { cardType: "Spell" }), []);
});

test("escolhe a moldura e traduz os valores", () => {
  assert.deepEqual(cards.map(frame), ["normal", "spell", "effect", "synchro"]);
  assert.equal(label(ATTRIBUTES, "DARK"), "TREVAS");
  assert.equal(label(ATTRIBUTES, "NEW"), "NEW");
});

test("monta a linha de tipo em português", () => {
  assert.deepEqual(cards.map(typeLine), [
    "Mago / Normal",
    "Magia Normal",
    "Demônio / Efeito",
    "Dragão / Sincro / Efeito",
  ]);
  assert.equal(
    typeLine({ id: 5, name: "Sogen", card_type: "Spell", property: "Field" }),
    "Magia de Campo",
  );
});

test("a linha de tipo pula a raça que falta, sem barra sobrando", () => {
  const card = {
    id: 6,
    name: "Sem raça",
    card_type: "Monster" as const,
    monster_types: ["Normal"],
  };
  assert.equal(typeLine(card), "Normal");
  assert.equal(typeLine({ id: 7, name: "Nada", card_type: "Monster" as const }), "");
});

test("a ficha tem moldura e tipo próprios", () => {
  const token = {
    id: -73915052,
    name: "Sheep Token",
    card_type: "Monster" as const,
    race: "Beast",
    monster_types: ["Token"],
  };
  assert.equal(frame(token), "token");
  assert.equal(typeLine(token), "Besta / Ficha");
});

test("mostra o texto no idioma escolhido e avisa quando o português falta ou não é oficial", () => {
  const card = { id: 1, name: "Pot", text: "Draw 2 cards.", source: "" };
  assert.deepEqual(cardText(card, "en"), { text: "Draw 2 cards." });
  assert.deepEqual(cardText(card, "pt"), {
    text: "Draw 2 cards.",
    note: "Sem texto em português: este é o texto em inglês.",
  });
  assert.deepEqual(cardText({ ...card, text_pt: "Compre 2 cards." }, "pt"), {
    text: "Compre 2 cards.",
  });
  assert.deepEqual(
    cardText({ ...card, text_pt: "Compre 2 cards.", text_pt_unofficial: true }, "pt"),
    {
      text: "Compre 2 cards.",
      note: "Tradução não oficial, feita pelo projeto.",
    },
  );
});

test("a imagem vem do site das imagens, no tamanho pedido; a de carta nova, do segundo site", () => {
  assert.equal(
    imageUrl(46986414, "p"),
    "https://gx-project-imagens.pages.dev/cards/p/46986414.webp",
  );
  assert.equal(
    imageUrl(46986414, "g"),
    "https://gx-project-imagens.pages.dev/cards/g/46986414.webp",
  );
  assert.equal(
    imageUrl(1016178681, "m"),
    "https://duel-project-imagens.pages.dev/cards/m/1016178681.webp",
  );
});

test("a política de segurança libera os dois sites das imagens, no Caddy e na prévia", () => {
  for (const file of ["../../cabecalhos.json", "../../../deploy/oracle/Caddyfile"]) {
    const allowed = readFileSync(new URL(file, import.meta.url), "utf8").match(
      /img-src [^;]*/,
    )?.[0];
    for (const code of [46986414, 1016178681])
      assert.ok(allowed?.includes(new URL(imageUrl(code, "p")).origin), file);
  }
});

test("só há o que limpar com algum filtro ou pacote fora do padrão", () => {
  assert.equal(filtersChanged(EMPTY_FILTERS, ""), false);
  assert.equal(filtersChanged({ ...EMPTY_FILTERS, q: "mago" }, ""), true);
  assert.equal(filtersChanged({ ...EMPTY_FILTERS, sort: "atk" }, ""), true);
  assert.equal(filtersChanged(EMPTY_FILTERS, "7"), true);
});

test("filtra pela banlist", () => {
  assert.deepEqual(filter({ banlist: "forbidden" }), ["Pot of Greed"]);
  assert.deepEqual(filter({ banlist: "limited" }), []);
});

test("os filtros vão para o endereço só quando mudam, e voltam iguais", () => {
  const filters = {
    ...EMPTY_FILTERS,
    q: "mago",
    banlist: "limited",
    atkMin: "1500",
    sort: "atk" as const,
    order: "desc" as const,
  };
  const query = new URLSearchParams(
    Object.entries(filtersQuery(filters)).filter(([, value]) => value !== ""),
  );
  assert.equal(query.toString(), "busca=mago&atk-min=1500&banlist=limited&ordem=atk&sentido=desc");
  assert.deepEqual(filtersFromQuery(query), filters);
});

test("ordem desconhecida no endereço volta para o padrão", () => {
  const filters = filtersFromQuery(new URLSearchParams("ordem=preco&sentido=para-cima&nivel=4"));
  assert.deepEqual(filters, { ...EMPTY_FILTERS, level: "4" });
});

const oddEyes: CardSummary = {
  id: 9,
  name: "Odd-Eyes Pendulum Dragon",
  card_type: "Monster",
  race: "Dragon",
  monster_types: ["Pendulum", "Effect"],
  level: 7,
  scale: 4,
  era: "arcv",
};
const utopia: CardSummary = { ...oddEyes, id: 10, monster_types: ["Xyz", "Effect"], level: 4 };

test("filtra pela época e pela escala de Pêndulo, e as duas ficam no endereço", () => {
  const filters = { ...EMPTY_FILTERS, era: "arcv", scale: "4" };
  assert.equal(matches(oddEyes, filters), true);
  assert.equal(matches({ ...oddEyes, era: "5ds" }, filters), false);
  assert.equal(matches({ ...oddEyes, scale: 1 }, filters), false);
  const query = filtersQuery(filters);
  assert.deepEqual([query.epoca, query.escala], ["arcv", "4"]);
  assert.deepEqual(filtersFromQuery(new URLSearchParams(query)), filters);
});

test("Xyz tem Classe, os outros têm Nível; os tipos novos saem em português", () => {
  assert.equal(levelText(oddEyes), "Nível 7");
  assert.equal(levelText(utopia), "Classe 4");
  assert.equal(levelText({ id: 1, name: "Pot of Greed" }), undefined);
  assert.equal(typeLine(oddEyes), "Dragão / Pêndulo / Efeito");
  assert.equal(typeLine({ ...utopia, race: "Wyrm" }), "Wyrm / Xyz / Efeito");
  assert.equal(frame(utopia), "xyz");
});

test("o texto do Pêndulo segue o idioma, e sem tradução fica o inglês", () => {
  const detail = { ...oddEyes, pendulum_text: "Scale", pendulum_text_pt: "Escala" };
  assert.equal(pendulumText(detail, "pt"), "Escala");
  assert.equal(pendulumText(detail, "en"), "Scale");
  assert.equal(pendulumText({ ...oddEyes, pendulum_text: "Scale" }, "pt"), "Scale");
});

const decodeTalker: CardSummary = {
  id: 11,
  name: "Decode Talker",
  card_type: "Monster",
  attribute: "DARK",
  race: "Cyberse",
  monster_types: ["Link", "Effect"],
  link: 3,
  arrows: 0x85,
  atk: 2300,
  era: "vrains",
};

test("Link conta no filtro de nível e sai em português, com a moldura dele", () => {
  assert.equal(matches(decodeTalker, { ...EMPTY_FILTERS, level: "3" }), true);
  assert.equal(matches(decodeTalker, { ...EMPTY_FILTERS, level: "4" }), false);
  assert.equal(matches(decodeTalker, { ...EMPTY_FILTERS, monsterType: "Link" }), true);
  assert.equal(typeLine(decodeTalker), "Ciberso / Link / Efeito");
  assert.equal(levelText(decodeTalker), undefined);
  assert.equal(frame(decodeTalker), "link");
});

test("o filtro de setas acha quem tem todas as marcadas, e fica no endereço", () => {
  const filters = { ...EMPTY_FILTERS, arrow: String(0x81) };
  assert.equal(matches(decodeTalker, filters), true);
  assert.equal(matches(decodeTalker, { ...EMPTY_FILTERS, arrow: String(0x82) }), false);
  assert.equal(matches(oddEyes, filters), false);
  assert.equal(filtersQuery(filters).seta, "129");
  assert.deepEqual(filtersFromQuery(new URLSearchParams("seta=129")), filters);
  assert.equal(filtersChanged(filters, ""), true);
  assert.equal(matches(oddEyes, { ...EMPTY_FILTERS, arrow: "cima" }), true);
});

test("a ordem por nível conta o número do Link, e a por DEF deixa o Link no fim", () => {
  const list = [oddEyes, decodeTalker, utopia].map((card) => ({ def: 2000, ...card }));
  const order = (sort: "level" | "def", direction: "asc" | "desc") =>
    sortCards(
      list.map((card) => (card.link ? { ...card, def: undefined } : card)),
      { ...EMPTY_FILTERS, sort, order: direction },
      "pt",
    ).map((card) => card.id);
  assert.deepEqual(order("level", "asc"), [11, 10, 9]);
  assert.equal(order("def", "desc").at(-1), 11);
  assert.equal(order("def", "asc").at(-1), 11);
  assert.equal(matches(decodeTalker, { ...EMPTY_FILTERS, defMin: "0" }), false);
});
