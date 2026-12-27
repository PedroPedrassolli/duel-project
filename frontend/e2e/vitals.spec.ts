import { expect, test, type Page } from "@playwright/test";
import { expectAccessible, mockCatalog, mockSession } from "./support.ts";

type Beacon = {
  route: string;
  device: string;
  metrics: Record<string, number>;
  details: Record<string, string | number>;
};

async function asPlayer(page: Page) {
  await page.addInitScript(() =>
    Object.defineProperty(Navigator.prototype, "webdriver", { get: () => false }),
  );
}

async function catchBeacons(page: Page) {
  const sent: Beacon[] = [];
  await page.route("**/api/vitals", (route) => {
    sent.push(route.request().postDataJSON());
    return route.fulfill({ status: 204 });
  });
  return sent;
}

async function leave(page: Page) {
  await page.evaluate(() => {
    Object.defineProperty(document, "visibilityState", { value: "hidden", configurable: true });
    document.dispatchEvent(new Event("visibilitychange"));
  });
}

test("ao sair da página, manda num pedido só as medidas da tela de entrada, sem ids", async ({
  page,
}) => {
  await asPlayer(page);
  await mockSession(page);
  const sent = await catchBeacons(page);
  await page.goto("/duelo/5");
  await expect(page.getByRole("link", { name: "Entre na sua conta" })).toBeVisible();

  await expect
    .poll(async () => {
      await leave(page);
      return sent.length;
    })
    .toBe(1);
  await leave(page);

  expect(sent).toHaveLength(1);
  const [beacon] = sent;
  expect([beacon?.route, beacon?.device]).toEqual(["/duelo/:id", "desktop"]);
  expect(Object.keys(beacon?.metrics ?? {})).toEqual(expect.arrayContaining(["FCP", "TTFB"]));
  for (const value of Object.values(beacon?.metrics ?? {})) expect(value).toBeGreaterThanOrEqual(0);
  expect(beacon?.details.navigation).toBe("navigate");
  for (const part of ["ttfb_wait", "ttfb_dns", "ttfb_connection", "ttfb_request"]) {
    expect(beacon?.details[part]).toBeGreaterThanOrEqual(0);
  }
});

test("cada tela manda o próprio INP, e cada saída da aba manda o que veio depois", async ({
  page,
}) => {
  await asPlayer(page);
  await mockSession(page);
  const sent = await catchBeacons(page);
  await page.goto("/termos");
  const terms = page.getByRole("heading", { level: 1 });
  await expect(terms).toBeVisible();
  await terms.click();
  await page.evaluate(() =>
    document.addEventListener("click", () => {
      const end = performance.now() + 120;
      while (performance.now() < end);
    }),
  );
  await page.getByRole("main").getByRole("link", { name: "Política de privacidade" }).click();
  const privacy = page.getByRole("heading", { level: 1, name: "Política de privacidade" });
  await expect(privacy).toBeVisible();
  await privacy.click();

  await expect
    .poll(async () => {
      await leave(page);
      return sent.map((beacon) => beacon.route).sort();
    })
    .toEqual(["/privacidade", "/termos"]);
  const landing = sent.find((beacon) => beacon.route === "/termos");
  const next = sent.find((beacon) => beacon.route === "/privacidade");
  expect(Object.keys(landing?.metrics ?? {})).toEqual(expect.arrayContaining(["FCP", "TTFB"]));
  expect(next?.metrics.INP).toBeGreaterThanOrEqual(100);
  expect(next?.metrics.FCP).toBeUndefined();

  await page.evaluate(() => {
    Object.defineProperty(document, "visibilityState", { value: "visible", configurable: true });
    document.dispatchEvent(new Event("visibilitychange"));
  });
  await leave(page);
  expect(sent).toHaveLength(2);
  await privacy.click();
  await expect
    .poll(async () => {
      await leave(page);
      return sent.map((beacon) => beacon.route).sort();
    })
    .toEqual(["/privacidade", "/privacidade", "/termos"]);
  expect(sent[2]?.metrics.INP).toBeGreaterThanOrEqual(100);
  expect(sent[2]?.metrics.TTFB).toBeUndefined();
});

test("a recarga vai marcada, para separar do primeiro acesso", async ({ page }) => {
  await asPlayer(page);
  await mockSession(page);
  const sent = await catchBeacons(page);
  await page.goto("/duelo/5");
  await expect(page.getByRole("link", { name: "Entre na sua conta" })).toBeVisible();
  await page.reload();
  await expect(page.getByRole("link", { name: "Entre na sua conta" })).toBeVisible();

  await expect
    .poll(async () => {
      await leave(page);
      return sent.map((beacon) => beacon.details.navigation);
    })
    .toContain("reload");
});

test.describe("no celular", () => {
  test.use({ hasTouch: true, isMobile: true, viewport: { width: 390, height: 844 } });

  test("o aparelho vai como celular", async ({ page }) => {
    await asPlayer(page);
    await mockSession(page);
    await mockCatalog(page);
    const sent = await catchBeacons(page);
    await page.goto("/cartas");

    await expect
      .poll(async () => {
        await leave(page);
        return sent.map((beacon) => [beacon.route, beacon.device]);
      })
      .toEqual([["/cartas", "mobile"]]);
  });
});

test("teste automático não entra nas medidas", async ({ page }) => {
  await mockSession(page);
  await mockCatalog(page);
  const sent = await catchBeacons(page);
  await page.goto("/cartas");
  await expect(page.getByRole("heading", { level: 1 })).toBeVisible();
  await page.waitForLoadState("networkidle");

  await leave(page);
  await page.waitForTimeout(300);
  expect(sent).toHaveLength(0);
});

const VITALS = [
  {
    route: "/cartas",
    visits: 120,
    metrics: {
      lcp: { p75: 2310, count: 118 },
      inp: { p75: 240, count: 60 },
      cls: { p75: 0.012, count: 118 },
      fcp: { p75: 1200, count: 120 },
      ttfb: { p75: null, count: 0 },
    },
    parts: {
      ttfb_wait: 40,
      ttfb_dns: 3210,
      ttfb_connection: null,
      ttfb_request: 120,
      lcp_load_delay: 3900,
      lcp_load_time: 1160,
      lcp_render: 77,
    },
    navigations: { navigate: 100, reload: 20 },
    targets: { lcp_target: "main>img.hero-card", cls_target: null },
  },
];

test("o admin vê o percentil 75 de cada medida por tela, por período e aparelho", async ({
  page,
}) => {
  await mockSession(page, { loggedIn: true, admin: true });
  const asked: string[] = [];
  await page.route("**/api/admin/**", (route) => {
    const url = new URL(route.request().url());
    if (url.pathname === "/api/admin/vitals") {
      asked.push(url.search);
      return route.fulfill({ json: { data: url.searchParams.get("days") === "28" ? [] : VITALS } });
    }
    return route.fulfill({ json: { data: [], meta: { next: null, counts: { new: 0 } } } });
  });
  await page.goto("/admin");
  await page
    .getByRole("navigation", { name: "Admin" })
    .getByRole("link", { name: "Desempenho" })
    .click();

  const item = page.getByRole("listitem").filter({ hasText: "/cartas" });
  await expect(item).toContainText("120 visitas");
  await expect(item).toContainText("2,3 s, bom (118 medidas)");
  await expect(item).toContainText("240 ms, precisa melhorar (60 medidas)");
  await expect(item).toContainText("0,012, bom (118 medidas)");
  await expect(item).toContainText("sem medida");
  await expect(item).toContainText("Como a página abriunova: 100, recarga: 20");
  await expect(item).toContainText("TTFB por parteespera 40 ms, DNS 3,2 s, resposta 120 ms");
  await expect(item).toContainText(
    "LCP por parteaté começar a baixar 3,9 s, baixando 1,2 s, esperando para desenhar 77 ms",
  );
  await expect(item).toContainText("Elemento do LCPmain>img.hero-card");
  await expect(item).not.toContainText("Elemento que mais pulou");
  await expectAccessible(page);

  await page.getByLabel("Aparelho").selectOption("Celular");
  await expect(page).toHaveURL("/admin/desempenho?aparelho=mobile");
  await page.getByLabel("Período").selectOption("Últimos 28 dias");
  await expect(page.getByText("Nenhuma visita medida nesse período.")).toBeVisible();
  expect(asked).toEqual(["?days=7", "?days=7&device=mobile", "?days=28&device=mobile"]);
});
