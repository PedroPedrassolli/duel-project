import { expect, test, type Page } from "@playwright/test";
import { expectAccessible, mockSession, apiError, mockCatalog, IMAGE } from "./support.ts";

const cards = [
  { id: 1, name: "Dark Magician", name_pt: "Mago Negro", card_type: "Monster", image: 46986414 },
  { id: 2, name: "Pot of Greed", name_pt: "Pote da Ganância", card_type: "Spell", image: 55144522 },
  { id: 3, name: "Clear World", name_pt: "Mundo Claro", card_type: "Spell", image: 511000306 },
];
const shop = {
  balance: 120,
  level: 3,
  packs: [
    {
      id: 10,
      name: "Beginner Monsters",
      price: 50,
      cards_per_pack: 5,
      available: true,
      hint: null,
      new: true,
      card_count: 3,
      missing: 1,
      ultra_left: 7,
      chances: { common: 75, rare: 18, ultra_rare: 2 },
    },
    {
      id: 11,
      name: "Making the Team 1",
      price: 100,
      cards_per_pack: 5,
      available: false,
      hint: "Chegue ao nível 27.",
      progress: 11,
      new: false,
      card_count: 3,
      missing: 3,
      ultra_left: null,
      chances: { common: 75 },
    },
  ],
};
const packs = [
  {
    id: 10,
    name: "Beginner Monsters",
    position: 1,
    card_count: 3,
    cover: 1,
    cover_image: 46986414,
    card_ids: [1, 2],
  },
  {
    id: 11,
    name: "Making the Team 1",
    position: 2,
    card_count: 3,
    cover: 2,
    cover_image: 55144522,
    card_ids: [3],
  },
];
const drawn = (id: number, rarity: string, isNew: boolean) => ({ id, rarity, new: isNew });
const opening = [
  drawn(1, "ultra_rare", true),
  drawn(2, "common", true),
  drawn(2, "common", false),
  drawn(3, "common", false),
  { ...drawn(1, "ultra_rare", false), rare_slot: true },
];

async function mockShop(page: Page, images: string[] = [], failFirst = false) {
  await page.route(/\.pages\.dev\//, (route) => {
    const url = new URL(route.request().url());
    images.push(url.pathname);
    if (failFirst && !url.search.includes("tentativa")) return route.abort();
    return route.fulfill(IMAGE);
  });
  await mockSession(page, { loggedIn: true });
  await mockCatalog(page, { cards, packs });
  await page.route("**/api/shop", (route) => route.fulfill({ json: { data: shop } }));
  await page.route("**/api/shop/seen", (route) => route.fulfill({ status: 204 }));
  const sent: unknown[] = [];
  await page.route("**/api/shop/purchases", (route) => {
    const body = route.request().postDataJSON() as { count: number };
    sent.push(body);
    const openings = Array.from({ length: body.count }, () => opening);
    return route.fulfill({ status: 201, json: { data: { balance: 70, openings } } });
  });
  return sent;
}

test("a prateleira mostra a capa, o saldo, o preço, o selo de novo e o caminho dos bloqueados", async ({
  page,
}) => {
  await mockShop(page);
  const seen = page.waitForRequest("**/api/shop/seen");
  await page.goto("/loja");

  await expect(page.getByText("Você tem 120 DP. Nível 3.")).toBeVisible();
  await expect(
    page.getByText("Nos pacotes, carta que você ainda não tem sai 3 vezes mais."),
  ).toBeVisible();
  await expect(page.getByRole("heading", { name: "Beginner Monsters" })).toBeVisible();
  await seen;
  const open = page.getByRole("listitem").filter({ hasText: "Beginner Monsters" });
  await expect(open.getByText("Novo", { exact: true })).toBeVisible();
  await expect(open.locator(".pack-cover img")).toHaveAttribute("src", /46986414/);
  await expect(open.locator(".pack-name")).toHaveText("Beginner Monsters");
  await expect(open.getByText("Ultra rara garantida em até 7 pacotes")).toBeVisible();
  await expect(open.getByRole("link", { name: "Faltam 1 de 3 cartas" })).toHaveAttribute(
    "href",
    "/colecao?pacote=10&ver=todas",
  );
  const locked = page.getByRole("listitem").filter({ hasText: "Making the Team 1" });
  await expect(locked).toContainText("Chegue ao nível 27.");
  await expect(
    locked.getByRole("progressbar", { name: "Caminho para liberar Making the Team 1" }),
  ).toHaveAttribute("value", "11");
  await expect(locked).toContainText("11%");
  await expect(locked).not.toContainText("Novo");
  await expect(locked).toContainText("Faltam 3 de 3 cartas");
  await expect(locked.getByRole("button")).toHaveCount(0);
  const ten = page.getByRole("button", { name: "Comprar 10 (500 DP)" });
  await expect(ten).toBeDisabled();
  expect((await ten.boundingBox())?.height ?? 0).toBeLessThan(50);
  await expect(page.getByText("Faltam 380 DP para comprar 10.")).toBeVisible();
  const color = (tile: typeof open) =>
    tile.evaluate((item) => getComputedStyle(item).getPropertyValue("--pack"));
  expect(await color(open)).not.toBe(await color(locked));
  await expect(locked.locator(".pack-stage")).toContainText("Trancado");
  await expect(page.getByRole("button", { name: "Comprar 1", exact: true })).toBeEnabled();
  await expectAccessible(page);
});

test("no computador, a prateleira fica em 3 colunas iguais mesmo com vários pacotes novos", async ({
  page,
}) => {
  const tile = shop.packs[0];
  const news = [10, 11, 12, 13, 14, 15].map((id) => ({ ...tile, id, name: `Pacote ${id}` }));
  await page.setViewportSize({ width: 1280, height: 800 });
  await mockShop(page);
  await page.route("**/api/shop", (route) =>
    route.fulfill({ json: { data: { ...shop, packs: news } } }),
  );
  await page.goto("/loja");
  await expect(page.getByRole("heading", { name: "Pacote 15" })).toBeVisible();

  const boxes = await page
    .locator(".pack-tile")
    .evaluateAll((tiles) => tiles.map((item) => item.getBoundingClientRect().toJSON()));
  expect(new Set(boxes.map((box) => Math.round(box.width))).size).toBe(1);
  expect(boxes.slice(0, 3).map((box) => box.y)).toEqual([boxes[0].y, boxes[0].y, boxes[0].y]);
  expect(boxes[3].y).toBeGreaterThan(boxes[0].y);
});

test("os filtros da loja: situação, cartas que faltam e ordem, guardados no endereço", async ({
  page,
}) => {
  await mockShop(page);
  await page.goto("/loja");
  const names = page.locator("ul.shelf > li h2");
  const filters = page.getByRole("search", { name: "Filtrar pacotes" });
  await expect(names).toHaveText(["Beginner Monsters", "Making the Team 1"]);
  await expect(filters.getByRole("status")).toHaveText("2 pacotes");
  await expect(filters.getByRole("button", { name: "Limpar filtros" })).toBeDisabled();

  await filters.getByRole("radio", { name: "Trancados" }).check();
  await expect(names).toHaveText(["Making the Team 1"]);
  await expect(filters.getByRole("status")).toHaveText("1 de 2 pacotes");
  await expect(page).toHaveURL(/\/loja\?situacao=trancados$/);
  await filters.getByRole("radio", { name: "Dá para comprar" }).check();
  await expect(names).toHaveText(["Beginner Monsters"]);
  await filters.getByRole("radio", { name: "Todos" }).check();

  await filters.getByLabel("Ordenar").selectOption("Mais cartas faltando");
  await expect(names).toHaveText(["Making the Team 1", "Beginner Monsters"]);
  await filters.getByRole("checkbox", { name: "Com cartas que faltam" }).check();
  await expect(names).toHaveCount(2);
  await expectAccessible(page);

  await page.reload();
  await expect(filters.getByLabel("Ordenar")).toHaveValue("faltam");
  await expect(filters.getByRole("checkbox", { name: "Com cartas que faltam" })).toBeChecked();
  await expect(names).toHaveText(["Making the Team 1", "Beginner Monsters"]);
  await filters.getByRole("button", { name: "Limpar filtros" }).click();
  await expect(page).toHaveURL(/\/loja$/);
  await expect(names).toHaveText(["Beginner Monsters", "Making the Team 1"]);
});

test("a busca acha o pacote pelo nome ou por uma carta dele, e diz qual carta ele tem", async ({
  page,
}) => {
  await mockShop(page);
  await page.goto("/loja");
  const names = page.locator("ul.shelf > li h2");
  const search = page.getByRole("searchbox", { name: "Buscar pacote ou carta" });

  await search.fill("TEAM");
  await expect(names).toHaveText(["Making the Team 1"]);
  await search.fill("ganancia");
  await expect(names).toHaveText(["Beginner Monsters"]);
  await expect(page.locator("ul.shelf > li").first()).toContainText("Tem Pote da Ganância");
  await expect(page).toHaveURL(/busca=ganancia/);
  await expectAccessible(page);

  await search.fill("carta que não existe");
  await expect(names).toHaveCount(0);
  const empty = page.getByText("Nenhum pacote com esses filtros.");
  await expect(empty).toBeVisible();
  await page.locator(".shop-empty").getByRole("button", { name: "Limpar filtros" }).click();
  await expect(search).toHaveValue("");
  await expect(names).toHaveCount(2);
});

test("a rede cai no meio da compra: tentar de novo manda a mesma chave e mostra a mesma compra", async ({
  page,
}) => {
  const sent = await mockShop(page);
  let drop = true;
  await page.route("**/api/shop/purchases", (route) => {
    if (!drop) return route.fallback();
    drop = false;
    sent.push(route.request().postDataJSON());
    return route.abort("internetdisconnected");
  });
  await page.goto("/loja");
  const buy = page.getByRole("button", { name: "Comprar 1", exact: true });
  await buy.click();
  await expect(page.getByRole("alert")).toHaveText(
    "Sem conexão com o servidor. Confira a internet e tente de novo.",
  );
  await buy.click();

  await expect(page.getByRole("dialog", { name: "Beginner Monsters" })).toBeVisible();
  const keys = (sent as { key: string }[]).map((body) => body.key);
  expect(keys).toEqual([keys[0], keys[0]]);

  await page.keyboard.press("Escape");
  await buy.click();
  await expect.poll(() => sent.length).toBe(3);
  expect((sent[2] as { key: string }).key).not.toBe(keys[0]);
});

test("dois toques seguidos em Comprar mandam a mesma chave: uma compra só", async ({ page }) => {
  const sent = await mockShop(page);
  await page.goto("/loja");
  await page.getByRole("button", { name: "Comprar 1", exact: true }).dblclick();

  await expect(page.getByRole("dialog", { name: "Beginner Monsters" })).toBeVisible();
  const keys = (sent as { key: string }[]).map((body) => body.key);
  expect(new Set(keys).size).toBe(1);
});

test("cada pacote mostra a chance de cada raridade e a da última carta", async ({ page }) => {
  await mockShop(page);
  await page.goto("/loja");

  const beginner = page.getByRole("listitem").filter({ hasText: "Beginner Monsters" });
  const table = beginner.getByRole("table", { name: "Chances em cada carta" });
  await expect(table).toBeHidden();
  await beginner.getByText("Ver as chances").click();
  await expect(table.getByRole("row")).toHaveText(["Comum78,9%", "Rara18,9%", "Ultra rara2,1%"]);
  await expect(beginner.getByText("Última carta")).toHaveText(
    "Última carta do pacote, sempre Rara ou melhor: Rara 90% · Ultra rara 10%.",
  );

  const team = page.getByRole("listitem").filter({ hasText: "Making the Team 1" });
  await team.getByText("Ver as chances").click();
  await expect(
    team.getByRole("table", { name: "Chances em cada carta" }).getByRole("row"),
  ).toHaveText(["Comum100%"]);
  await expect(team.getByText("Última carta")).toHaveCount(0);
  await expectAccessible(page);
});

test("sem conexão, a loja diz o que houve e tenta de novo", async ({ page }) => {
  await mockShop(page);
  let offline = true;
  await page.route("**/api/shop", (route) =>
    offline ? route.abort("internetdisconnected") : route.fallback(),
  );
  await page.goto("/loja");
  await expect(page.getByRole("main").getByRole("alert")).toContainText(
    "Não deu para carregar a loja. Sem conexão com o servidor.",
  );
  await expectAccessible(page);
  offline = false;
  let release = () => {};
  const held = new Promise<void>((resolve) => (release = resolve));
  await page.route("**/api/shop", async (route) => {
    await held;
    return route.fallback();
  });
  const retry = page.getByRole("button", { name: "Tentar de novo" });
  await retry.click();
  await expect(retry).toHaveAttribute("aria-busy", "true");
  await expect(retry).toBeDisabled();
  await expect(page.getByRole("main").getByRole("alert")).toContainText("Sem conexão");
  release();
  await expect(page.getByRole("heading", { name: "Beginner Monsters" })).toBeVisible();
  await expect(retry).toHaveCount(0);
});

test("enquanto a compra carrega, os botões travam e o tocado gira", async ({ page }) => {
  await mockShop(page);
  let release = () => {};
  const held = new Promise<void>((resolve) => (release = resolve));
  await page.route("**/api/shop/purchases", async (route) => {
    await held;
    return route.fallback();
  });
  await page.goto("/loja");
  const banner = page.getByRole("banner");
  await expect(banner.getByText("1.234 DP", { exact: true })).toBeVisible();

  const buyOne = page.getByRole("button", { name: "Comprar 1", exact: true });
  await buyOne.click();
  await expect(buyOne).toHaveAttribute("aria-busy", "true");
  await expect(buyOne).toBeDisabled();
  await expect(buyOne.locator(".spinner")).toBeVisible();
  const buyTen = page.getByRole("button", { name: "Comprar 10 (500 DP)" });
  await expect(buyTen).toBeDisabled();
  await expect(buyTen).not.toHaveAttribute("aria-busy");

  release();
  await expect(page.getByRole("dialog", { name: "Beginner Monsters" })).toBeVisible();
});

test("comprar abre o pacote em tela cheia: as cinco lado a lado para virar, a mais rara com brilho", async ({
  page,
}) => {
  const images: string[] = [];
  const sent = await mockShop(page, images);
  await page.goto("/loja");
  await page.getByRole("button", { name: "Comprar 1", exact: true }).click();

  const dialog = page.getByRole("dialog", { name: "Beginner Monsters" });
  await expect(dialog).toBeVisible();
  const status = dialog.getByRole("status");
  await expect(status).toHaveText("0 de 5 cartas viradas.");
  await expect
    .poll(() => images)
    .toEqual(expect.arrayContaining(["/cards/m/46986414.webp", "/cards/m/55144522.webp"]));
  const featured = dialog.getByRole("listitem").last();
  await expect(featured).toHaveClass(/featured/);
  await expect(featured).toContainText("Rara ou melhor");
  await dialog.getByRole("button", { name: "Virar a carta 1" }).click();
  const first = dialog.getByRole("listitem").first();
  await expect(first.getByRole("img", { name: "Mago Negro" })).toBeVisible();
  await expect(first).toContainText("Ultra Rara");
  await expect(first).toContainText("Nova");
  await expect(dialog.getByRole("button", { name: "Virar a carta 2" })).toBeFocused();

  await dialog.getByRole("button", { name: "Virar todas" }).click();
  await expect(status).toHaveText("5 de 5 cartas viradas.");
  await expect(featured.getByRole("img", { name: "Mago Negro" })).toBeVisible();
  await expect(dialog.getByText("Nova")).toHaveCount(2);
  const tops = await dialog
    .getByRole("listitem")
    .evaluateAll((items) => items.map((item) => Math.round(item.getBoundingClientRect().top)));
  expect(new Set(tops).size).toBe(1);
  await expect(dialog).toContainText(
    "Mago Negro, Pote da Ganância, Pote da Ganância, Mundo Claro e Mago Negro",
  );
  await expect(dialog.getByRole("link", { name: "Ver na coleção" })).toHaveAttribute(
    "href",
    "/colecao?pacote=10&ver=todas",
  );
  await expect(dialog.getByRole("img", { name: "Mundo Claro" })).toHaveAttribute(
    "src",
    /511000306/,
  );
  await expect(dialog).toContainText("Saldo: 70 DP.");
  await expect(dialog.getByRole("button", { name: "Abrir outro (50 DP)" })).toBeFocused();
  await expectAccessible(page);

  await dialog.getByRole("button", { name: "Abrir outro (50 DP)" }).click();
  await expect(status).toHaveText("0 de 5 cartas viradas.");
  expect(sent).toHaveLength(2);
  expect(sent[1]).toMatchObject({ pack_id: 10, count: 1 });

  await dialog.getByRole("button", { name: "Virar todas" }).click();
  await dialog.getByRole("button", { name: "Voltar à loja" }).click();
  await expect(dialog).toBeHidden();
  await expect(page.getByRole("button", { name: "Comprar 1", exact: true })).toBeVisible();
});

test("no celular, o pacote fica ao lado das informações e a abertura põe 3 cartas e depois 2", async ({
  page,
}) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await mockShop(page);
  await page.goto("/loja");
  const tile = page.getByRole("listitem").filter({ hasText: "Beginner Monsters" });
  const stage = await tile.locator(".pack-stage").boundingBox();
  const title = await tile.getByRole("heading", { name: "Beginner Monsters" }).boundingBox();
  expect(title?.x ?? 0).toBeGreaterThan((stage?.x ?? 0) + (stage?.width ?? 0) - 1);
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(390);

  await page.getByRole("button", { name: "Comprar 1", exact: true }).click();
  const dialog = page.getByRole("dialog", { name: "Beginner Monsters" });
  await dialog.getByRole("button", { name: "Virar todas" }).click();
  const tops = await dialog
    .getByRole("listitem")
    .evaluateAll((items) => items.map((item) => Math.round(item.getBoundingClientRect().top)));
  expect(new Set(tops.slice(0, 3)).size).toBe(1);
  expect(tops[3]).toBeGreaterThan(tops[0] ?? 0);
  await expectAccessible(page);
});

test("no celular, a busca da loja mostra a dica inteira, de 320 a 390 px", async ({ page }) => {
  await mockShop(page);
  for (const width of [320, 390]) {
    await page.setViewportSize({ width, height: 800 });
    await page.goto("/loja");
    const search = page.getByRole("searchbox", { name: "Buscar pacote ou carta" });
    const room = await search.evaluate((input: HTMLInputElement) => {
      const style = getComputedStyle(input);
      const context = document.createElement("canvas").getContext("2d");
      if (!context) return -1;
      context.font = `${style.fontWeight} ${style.fontSize} ${style.fontFamily}`;
      const free =
        input.clientWidth - parseFloat(style.paddingLeft) - parseFloat(style.paddingRight);
      return free - context.measureText(input.placeholder).width;
    });
    expect(room, `${width}px`).toBeGreaterThanOrEqual(0);
  }
});

test("a abertura tem raios de luz e a 5ª carta em dourado, e segue a velocidade das animações do duelo", async ({
  page,
}) => {
  await mockShop(page);
  await page.goto("/loja");
  await page.getByRole("button", { name: "Comprar 1", exact: true }).click();
  const dialog = page.getByRole("dialog", { name: "Beginner Monsters" });
  await expect(dialog).toHaveAttribute("data-motion", "normal");
  const rays = () =>
    dialog
      .locator(".pack-screen")
      .evaluate((screen) => getComputedStyle(screen, "::before").animationName);
  expect(await rays()).toBe("rays-turn");
  await dialog.getByRole("button", { name: "Virar todas" }).click();
  expect(
    await dialog.locator(".foil").evaluate((foil) => getComputedStyle(foil).boxShadow),
  ).toContain("rgb(242, 196, 90)");
  expect(
    await dialog
      .locator(".pack-cards .face")
      .first()
      .evaluate((face) => getComputedStyle(face).animationName),
  ).toBe("flip-in");
  await page.emulateMedia({ reducedMotion: "reduce" });
  await expect(dialog.locator(".pack-cards .face").first()).toHaveCSS(
    "animation-name",
    "show-card",
  );
  expect(await rays()).toBe("none");
  await page.emulateMedia({ reducedMotion: "no-preference" });
  await dialog.getByRole("button", { name: "Fechar o pacote" }).click();

  await page.evaluate(() => localStorage.setItem("gx-animacoes-do-duelo", "off"));
  await page.getByRole("button", { name: "Comprar 1", exact: true }).click();
  await expect(dialog).toHaveAttribute("data-motion", "off");
  expect(await rays()).toBe("none");
  await dialog.getByRole("button", { name: "Virar todas" }).click();
  expect(
    await dialog
      .locator(".pack-cards .face")
      .first()
      .evaluate((face) => getComputedStyle(face).animationName),
  ).toBe("none");
  await expectAccessible(page);
});

test("a imagem que falha dá lugar ao verso da carta na hora e volta na nova tentativa", async ({
  page,
}) => {
  await mockShop(page, [], true);
  await page.goto("/loja");
  await page.getByRole("button", { name: "Comprar 1", exact: true }).click();
  const dialog = page.getByRole("dialog");
  await dialog.getByRole("button", { name: "Virar a carta 2" }).click();
  const card = dialog.getByRole("listitem").nth(1);

  await expect(card.getByRole("img", { name: "Pote da Ganância" })).toHaveClass(
    /card-placeholder/,
    { timeout: 700 },
  );
  await expect(card.locator("img")).toHaveAttribute("src", /tentativa=1/);
  await expect(card.locator(".card-placeholder")).toHaveCount(0);
});

test("enquanto o catálogo não chega, as cartas viradas esperam fechadas", async ({ page }) => {
  await mockShop(page);
  let release = () => {};
  const arrived = new Promise<void>((resolve) => (release = resolve));
  await page.route("**/api/cards", async (route) => {
    await arrived;
    await route.fulfill({ json: { data: cards } });
  });
  await page.goto("/loja");
  await page.getByRole("button", { name: "Comprar 1", exact: true }).click();
  const dialog = page.getByRole("dialog");
  await dialog.getByRole("button", { name: "Virar todas" }).click();

  await expect(dialog.getByText("Carregando as cartas…")).toBeVisible();
  await expect(dialog.locator(".card-placeholder, .face img")).toHaveCount(0);
  release();
  await expect(dialog.getByRole("status")).toHaveText("5 de 5 cartas viradas.");
  await expect(dialog.getByRole("img", { name: "Mago Negro" }).first()).toBeVisible();
});

test("comprar 10 abre um pacote por vez, cada um com as 5 cartas dele", async ({ page }) => {
  await mockShop(page);
  await page.route("**/api/shop", (route) =>
    route.fulfill({ json: { data: { ...shop, balance: 1000 } } }),
  );
  await page.goto("/loja");
  await page.getByRole("button", { name: "Comprar 10 (500 DP)" }).click();

  const dialog = page.getByRole("dialog");
  const status = dialog.getByRole("status");
  const cardsOfPack = dialog.getByRole("list", { name: "Cartas do pacote" }).getByRole("listitem");
  for (let number = 1; number <= 10; number++) {
    await expect(
      dialog.getByRole("heading", { name: `Pacote ${number} de 10: Beginner Monsters` }),
    ).toBeVisible();
    await expect(status).toHaveText("0 de 5 cartas viradas.");
    await expect(cardsOfPack).toHaveCount(5);
    await expect(dialog.getByText("Rara ou melhor")).toHaveCount(1);
    await dialog.getByRole("button", { name: "Virar todas" }).click();
    await expect(status).toHaveText("5 de 5 cartas viradas.");
    if (number < 10) {
      const next = dialog.getByRole("button", { name: "Abrir o próximo pacote" });
      await expect(next).toBeFocused();
      await next.click();
    }
  }
  await expect(dialog.getByRole("button", { name: "Abrir o próximo pacote" })).toHaveCount(0);
  await expect(dialog.getByRole("button", { name: "Abrir outro (50 DP)" })).toBeEnabled();
  await page.keyboard.press("Escape");
  await expect(dialog).toBeHidden();
  await expect(page.getByRole("button", { name: "Comprar 1", exact: true })).toBeVisible();
});

test("na compra de 10, Ver tudo pula as aberturas e lista as cartas, as novas primeiro", async ({
  page,
}) => {
  await mockShop(page);
  await page.route("**/api/shop", (route) =>
    route.fulfill({ json: { data: { ...shop, balance: 1000 } } }),
  );
  await page.goto("/loja");
  await page.getByRole("button", { name: "Comprar 10 (500 DP)" }).click();

  const dialog = page.getByRole("dialog");
  await dialog.getByRole("button", { name: "Ver tudo" }).click();
  await expect(
    dialog.getByRole("heading", { name: "Beginner Monsters: 10 pacotes" }),
  ).toBeVisible();
  await expect(dialog.getByRole("status")).toHaveText("Todas as 50 cartas da compra.");
  await expect(
    dialog.getByRole("list", { name: "Cartas da compra" }).getByRole("listitem"),
  ).toHaveText([
    "Mago NegroUltra RaraNova20 cópias",
    "Pote da GanânciaComumNova20 cópias",
    "Mundo ClaroComum10 cópias",
  ]);
  await expect(dialog.getByRole("button", { name: "Pacote 1", exact: true })).toBeFocused();
  await expectAccessible(page);

  await dialog.getByRole("button", { name: "Pacote 3", exact: true }).click();
  await expect(
    dialog.getByRole("heading", { name: "Pacote 3 de 10: Beginner Monsters" }),
  ).toBeVisible();
  await expect(dialog.getByRole("status")).toHaveText("5 de 5 cartas viradas.");
  await expect(dialog.getByRole("button", { name: "Abrir o próximo pacote" })).toBeFocused();
});

test("sem DP para mais um, Abrir outro desativa e diz quanto falta", async ({ page }) => {
  await mockShop(page);
  await page.route("**/api/shop/purchases", (route) =>
    route.fulfill({ status: 201, json: { data: { balance: 20, openings: [opening] } } }),
  );
  await page.goto("/loja");
  await page.getByRole("button", { name: "Comprar 1", exact: true }).click();

  const dialog = page.getByRole("dialog", { name: "Beginner Monsters" });
  await dialog.getByRole("button", { name: "Virar todas" }).click();
  await expect(dialog.getByRole("button", { name: "Abrir outro (50 DP)" })).toBeDisabled();
  await expect(dialog).toContainText("Faltam 30 DP para abrir outro.");
});

test("no topo da loja, o conversor e o código secreto, que se monta nos botões e libera o pacote", async ({
  page,
}) => {
  await mockShop(page);
  const sent: unknown[] = [];
  await page.route("**/api/shop/codes", (route) => {
    const body = route.request().postDataJSON();
    sent.push(body);
    if (body.code === "↑↓") {
      return route.fulfill({
        status: 201,
        json: { data: { packs: ["Midday Constellation"], again: false, dp: 0, cards: [] } },
      });
    }
    return route.fulfill(apiError(422, "Esse código não libera nada."));
  });
  await page.goto("/loja");

  const tools = page.locator(".shop-tools");
  await expect(tools.getByRole("link", { name: "Conversor de cartas" })).toHaveAttribute(
    "href",
    "/loja/conversor",
  );
  const shelfTop = await page.locator("ul.shelf").boundingBox();
  const toolsTop = await tools.boundingBox();
  expect(toolsTop?.y ?? Infinity).toBeLessThan(shelfTop?.y ?? 0);
  await tools.getByRole("button", { name: "Código secreto" }).click();
  const dialog = page.getByRole("dialog", { name: "Código secreto" });

  const send = dialog.getByRole("button", { name: "Enviar o código" });
  await expect(send).toBeDisabled();
  await dialog.getByRole("button", { name: "Xis" }).click();
  await send.click();
  await expect(dialog.getByRole("alert")).toHaveText("Esse código não libera nada.");
  await expectAccessible(page);

  await dialog.getByRole("button", { name: "Apagar" }).click();
  await dialog.getByRole("button", { name: "Cima" }).click();
  await dialog.getByRole("button", { name: "Baixo" }).click();
  await expect(dialog.getByLabel("Código digitado")).toHaveText("↑↓");
  await send.click();
  await expect(dialog.getByText("Pacote liberado: Midday Constellation.")).toBeVisible();
  await expect(dialog.getByLabel("Código digitado")).toHaveText("…");
  expect(sent).toEqual([{ code: "×" }, { code: "↑↓" }]);
  await dialog.getByRole("button", { name: "Fechar" }).click();
  await expect(dialog).toBeHidden();
});

test("o código de um disco dá DP e cartas uma vez só, e depois só confirma o pacote", async ({
  page,
}) => {
  await mockShop(page);
  const gods = [
    {
      id: 901,
      name: "Slifer the Sky Dragon",
      name_pt: "Slifer, o Dragão Celeste",
      image: 10000020,
    },
    { id: 902, name: "The Winged Dragon of Ra", name_pt: "O Dragão Alado de Rá", image: 10000010 },
  ];
  let used = false;
  await page.route("**/api/shop/codes", (route) => {
    const data = used
      ? { packs: ["Crush On You"], again: true, dp: 0, cards: [] }
      : { packs: ["Crush On You"], again: false, dp: 10000, cards: gods };
    used = true;
    return route.fulfill({ status: 201, json: { data } });
  });
  const refreshed = page.waitForRequest("**/api/shop");
  await page.goto("/loja");
  await refreshed;

  await page.getByRole("button", { name: "Código secreto" }).click();
  const dialog = page.getByRole("dialog", { name: "Código secreto" });
  await dialog.getByRole("button", { name: "Esquerda" }).click();
  const again = page.waitForRequest("**/api/shop");
  await dialog.getByRole("button", { name: "Enviar o código" }).click();

  const result = dialog.locator(".code-result");
  await expect(result).toContainText("Você ganhou 10.000 DP e 2 cartas:");
  await expect(result.getByRole("listitem")).toHaveText([
    "Slifer, o Dragão Celeste",
    "O Dragão Alado de Rá",
  ]);
  await expect(result.getByRole("link", { name: "sua coleção" })).toHaveAttribute(
    "href",
    "/colecao",
  );
  await expect(result).toContainText("Pacote liberado: Crush On You.");
  await again;
  await expectAccessible(page);

  await dialog.getByRole("button", { name: "Esquerda" }).click();
  await dialog.getByRole("button", { name: "Enviar o código" }).click();
  await expect(result).toHaveText(
    "Você já tinha usado esse código nesta conta.Pacote liberado: Crush On You.",
  );
});
